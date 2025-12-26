//
//  Created by qubasta on 23.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Metal
import CoreImage
import CoreGraphics
import QuartzCore

/*
Render from the layer tree, to a metal texture.

Code ideas from:
https://stackoverflow.com/questions/56150363/rendering-animated-calayer-off-screen-using-carenderer-with-mtltexture
*/

/*
 Related to black frames, and "Core Image defers the rendering until the client requests the access to the frame buffer, i.e. CVPixelBufferLockBaseAddress."
 https://stackoverflow.com/questions/56018503/making-cicontext-renderciimage-cvpixelbuffer-work-with-avassetwriter

 Regarding CARenderer owning the layer:
 https://stackoverflow.com/questions/73467494/carenderer-draws-nothing-into-bound-texture
 */

/*
 Discussion on drawing on a background thread
 https://stackoverflow.com/questions/51812966/is-drawing-to-an-mtkview-or-cametallayer-required-to-take-place-on-the-main-thre#comment90593639_51814181
 */

/*
 Using the queue (kCARendererMetalCommandQueue):
 Below is some code that uses it. It passes the command queue directly to the CARenderer.
 https://github.com/jrmuizel/carenderer-yuv/blob/main/main.mm
 */

/*
 Not directly related to CARenderer, but one of the better articles I've seen on metal in general:
 https://medium.com/@nathan.fooo/real-time-player-with-metal-part-1-3a670f33417d
 */

// for some reason this has to be done on main, else the resulting texture is pink (ALL THE TIME)

@MainActor
public final class LayerCARenderer: @preconcurrency TextureProvider {
    private let stack: MetalStack
    private var renderer: CARenderer?
    private var running = true
    private let clearColor: MTLClearColor
    private let boxes: [TextureBox]
    private var nextIndex = 0
    private var currentIndex = 0
    private var surfaces: [MetalSurface] = []

    public init(
        stack: MetalStack
    ) throws {
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        boxes = Array(repeating: TextureBox(), count: stack.framesCount)
        self.stack = stack
    }

    deinit {
        renderer?.layer = nil
    }

    public func cleanUp() {
        running = false
        renderer?.layer = nil
        CATransaction.flush()
        CATransaction.commit()
    }

    public func textureBox(atIndex: Int) -> TextureBox {
        boxes[atIndex]
    }
    
    public func lastSurface() -> MetalSurface {
        surfaces[currentIndex]
    }

    public func render(layer: CALayer) throws -> MTLTexture? {
        guard running else {
            return nil
        }

        let width = Int(layer.bounds.size.width)
        let height = Int(layer.bounds.size.height)
        let index = nextIndex
        try makeSurfacesIfNeeded(width: width, height: height)
        let target = surfaces[index].texture
        let renderer = makeRenderer(target: target, layer: layer)
        target.label = "LayerRendererTarget"

        let renderDesc: MTLRenderPassDescriptor
        if stack.sampleCount > 1 {
            let msaaTexture = try stack.device.makeTexture(descriptor: .makeMultisampleTextureDescriptor(
                width: width,
                height: height,
                pixelFormat: stack.pixelFormat,
                sampleCount: stack.sampleCount
            )).get(elseThrow: MetalError.cantMakeTexture)
            renderDesc = MTLRenderPassDescriptor.makeMultisampleResolve(
                clearColor: clearColor,
                msaaTexture: msaaTexture,
                resolveTexture: target
            )
        } else {
            renderDesc = MTLRenderPassDescriptor.make(
                clearColor: clearColor,
                texture: target
            )
        }
        if let commandBuffer = stack.commandQueue.makeCommandBuffer(),
            let encoder: MTLRenderCommandEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderDesc) {
            encoder.label = "LayerClearTarget"
            encoder.endEncoding()
            commandBuffer.commit()
            commandBuffer.waitUntilCompleted()

            // A CARenderer; already bound to a CALayer root and using some MTLTexture as a target
            renderer.beginFrame(atTime: CACurrentMediaTime(), timeStamp: nil)
            renderer.addUpdate(layer.bounds)
            renderer.render()
            renderer.endFrame()
 
            commandBuffer.waitUntilCompleted()

            currentIndex = index
            nextIndex = (nextIndex + 1) % stack.framesCount
            boxes[index].value = target
        }

        return target
    }

    private func makeSurfacesIfNeeded(width: Int, height: Int) throws {
        guard surfaces.isEmpty || surfaces.first?.width != width || surfaces.first?.height != height else { return }

        surfaces = try (0..<stack.framesCount).map { _ in
            try MetalSurface(device: stack.device, width: width, height: height)
                .get(elseThrow: MetalError.cantMakeTexture)
        }
    }

    private func makeRenderer(
        target: MTLTexture,
        layer: CALayer
    ) -> CARenderer {
        if let renderer, renderer.bounds.equalTo(layer.bounds), renderer.layer == layer {
            renderer.setDestination(target)
            return renderer
        }
        //let renderer = CARenderer(mtlTexture: target)
        let renderer = CARenderer(mtlTexture: target, options: [kCARendererMetalCommandQueue: stack.commandQueue])
        renderer.layer = layer
        renderer.bounds = layer.bounds
        self.renderer = renderer

        return renderer
    }
}
