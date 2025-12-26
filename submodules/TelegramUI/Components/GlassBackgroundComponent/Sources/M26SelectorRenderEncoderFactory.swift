//
//  Created by qubasta on 26.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//

import QuartzCore
import Foundation
@preconcurrency import Metal
@preconcurrency import MetalView
import simd
import MetalPerformanceShaders
import Display
import UIKit

struct M26SelectorViewContext: Sendable {
    let color: UIColor
    let selectorSize: CGSize
    let parentOffset: CGPoint
}

struct M26SelectorMetalContext: Sendable {
    let size: vector_float2
    let parentSize: vector_float2
    let deltaSize: vector_float2
    let transform: matrix_float3x3
    let color: vector_float4
}

struct M26SelectorRenderEncoderFactory: RenderEncoderFactory {
    let stack: MetalStack
    let renderPipelineState: MTLRenderPipelineState
    let plane: MetalPlane
    let uniformBuffer: MTLBuffer
    let contextBuffer: MTLBuffer
    let viewContext: @Sendable @MainActor () -> M26SelectorViewContext
    let backgroundLayerID: MetalSharedLayerID
    let localLayerIDs: [MetalSharedLayerID]

    init(
        stack: MetalStack,
        backgroundLayerID: MetalSharedLayerID,
        localLayerIDs: [MetalSharedLayerID],
        viewContext: @Sendable @MainActor @escaping () -> M26SelectorViewContext,
    ) throws {
        self.stack = stack
        let bundle = try Bundle(for: M26BackgroundNode.self).childBundle(named: "GlassUIBundle")
        let systemLibrary = try stack.device.makeDefaultLibrary(bundle: bundle)
        self.renderPipelineState = try stack.device.makeRenderPipelineState(
            library: MetalLibrary(
                library: systemLibrary,
                vertexMainName: "vertex_main",
                fragmentMainName: "fragment_selector"
            ),
            pixelFormat: stack.pixelFormat,
            isBlendingEnabled: true,
            sampleCount: stack.sampleCount,
            label: "SelectorRender"
        )

        plane = try stack.device.makePlane()
        uniformBuffer = try stack.device.makeUnformBuffer(
            framesCount: stack.framesCount
        )
        contextBuffer = try stack.device.makeContextBuffer(
            type: MetalBaseContext.self,
            framesCount: stack.framesCount
        )
        self.viewContext = viewContext
        self.backgroundLayerID = backgroundLayerID
        self.localLayerIDs = localLayerIDs
    }

    @MainActor
    func makeEncoders(
        makeDrawable: @MainActor @Sendable @escaping () -> (any CAMetalDrawable)?,
        context: MetalBaseContext
    ) -> [RenderEncoder] {
        return [
            SelectorRenderEncoder(
                baseContext: context,
                viewContext: viewContext(),
                contextBuffer: contextBuffer,
                uniformBuffer: uniformBuffer,
                plane: plane,
                renderPipelineState: renderPipelineState,
                device: stack.device,
                clearColor: stack.clearColor,
                pixelFormat: stack.pixelFormat,
                sampleCount: stack.sampleCount,
                framesCount: stack.framesCount,
                superSamplingRate: stack.superSamplingRate,
                makeDrawable: makeDrawable,
                backgroundLayerID: backgroundLayerID,
                localLayerIDs: localLayerIDs
            )
        ]
    }
}

private struct SelectorRenderEncoder: RenderEncoder {
    let baseContext: MetalBaseContext
    let viewContext: M26SelectorViewContext
    let contextBuffer: MTLBuffer
    let uniformBuffer: MTLBuffer
    let plane: MetalPlane

    let renderPipelineState: MTLRenderPipelineState
    let device: MTLDevice
    let clearColor: MTLClearColor
    let pixelFormat: MTLPixelFormat
    let sampleCount: Int
    let framesCount: Int
    let superSamplingRate: Int
    let makeDrawable: @MainActor @Sendable () -> (any CAMetalDrawable)?
    let backgroundLayerID: MetalSharedLayerID
    let localLayerIDs: [MetalSharedLayerID]

    @MainActor
    func encode(
        frameIndex: Int,
        commandBuffer: MTLCommandBuffer
    ) throws {
        let backgroundTexture = MetalSharedTextures.provider(onLayer: backgroundLayerID)?.textureBox(atIndex: frameIndex).value
        let layerTextureBoxes = localLayerIDs.map {
            MetalSharedTextures.provider(onLayer: $0)?.textureBox(atIndex: frameIndex)
        }
        guard
            let drawable = makeDrawable()
        else {
            throw MetalEncoderError.missingResources
        }
        let width = drawable.texture.width
        let height = drawable.texture.height
        let msaaTexture = device.makeTexture(descriptor: .makeMultisampleTextureDescriptor(
            width: width,
            height: height,
            pixelFormat: pixelFormat,
            sampleCount: sampleCount,
        ))
        guard let msaaTexture else {
            throw MetalEncoderError.missingResources
        }
        let croppedParentLayer = try device.makeTexture(descriptor: .makeReadableTextureDescriptor(
            width: Int(width / superSamplingRate),
            height: Int(height / superSamplingRate),
            pixelFormat: backgroundTexture?.pixelFormat ?? pixelFormat
        )).get(elseThrow: MetalError.cantMakeTexture)

        let offset = viewContext.parentOffset
        if let backgroundTexture,
           CGFloat(backgroundTexture.width) - offset.x > 0,
           CGFloat(backgroundTexture.height) - offset.y > 0
        {
            let blitEncoder = try commandBuffer.makeBlitCommandEncoder()
                .get(elseThrow: MetalError.cantMakeBlitEncoder)
            try encodeCopyCommand(
                blitEncoder,
                from: backgroundTexture,
                target: croppedParentLayer,
                offset: offset
            )
        } else {
            throw MetalError.cantMakeTexture
        }

        let renderableContext = RenderContextBuffer(
            context: makeSelectorContext(
                baseContext: baseContext,
                viewContext: viewContext
            ),
            buffer: contextBuffer
        )
        uniformBuffer.uniformUpdate(
            atIndex: frameIndex,
            width: width,
            height: height
        )
        renderableContext.update(frame: frameIndex)

        let renderPassDescriptor = MTLRenderPassDescriptor.makeMultisampleResolve(
            clearColor: clearColor,
            msaaTexture: msaaTexture,
            resolveTexture: drawable.texture
        )
        do {
            let renderEncoder = try commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)
                .get(elseThrow: MetalError.cantMakeRenderEncoder)
            try encodeRender(
                renderEncoder,
                backgroundTexture: croppedParentLayer,
                layerTextureBoxes: layerTextureBoxes,
                renderableContext: renderableContext,
                index: frameIndex
            )
        }
        commandBuffer.present(drawable)
    }
    
    private func makeSelectorContext(
        baseContext: MetalBaseContext,
        viewContext: M26SelectorViewContext
    ) -> M26SelectorMetalContext {
        M26SelectorMetalContext(
            size: viewContext.selectorSize.scaled(CGFloat(superSamplingRate)).simd,
            parentSize: baseContext.size,
            deltaSize: baseContext.deltaSize,
            transform: baseContext.transform.scaledTranslation(Float(superSamplingRate)),
            color: viewContext.color.simd,
        )
    }

    private func encodeRender(
        _ renderEncoder: MTLRenderCommandEncoder,
        backgroundTexture: MTLTexture,
        layerTextureBoxes: [TextureBox?],
        renderableContext: RenderContextBuffer<M26SelectorMetalContext>,
        index: Int
    ) throws {
        renderEncoder.label = "SelectorRenderResolve"

        renderEncoder.setRenderPipelineState(renderPipelineState)
        renderEncoder.setVertexBuffer(plane.vertices, offset: 0, index: 0)
        renderEncoder.setVertexBuffer(uniformBuffer, offset: MemoryLayout<MetalUniforms>.alignForMetal() * index, index: 1)

        renderEncoder.setFragmentBuffer(
            renderableContext.buffer,
            offset: renderableContext.offset * index,
            index: 0
        )
        renderEncoder.setFragmentTexture(backgroundTexture, index: 0)
        for (index, box) in layerTextureBoxes.enumerated() {
            renderEncoder.setFragmentTexture(box?.value, index: index + 1)
            if let fence = box?.fence {
                renderEncoder.waitForFence(fence, before: .fragment)
            }
        }

        let indexBuffer = plane.indices
        renderEncoder.drawIndexedPrimitives(
            type: .triangle,
            indexCount: indexBuffer.length / MemoryLayout<MetalIndex>.size,
            indexType: MetalIndex.indexType,
            indexBuffer: indexBuffer,
            indexBufferOffset: 0
        )
        renderEncoder.endEncoding()
    }

    private func encodeCopyCommand(
        _ blitEncoder: MTLBlitCommandEncoder,
        from: MTLTexture,
        target: MTLTexture,
        fence: MTLFence? = nil,
        offset: CGPoint = .zero
    ) throws {
        blitEncoder.label = "SelectorCopyBlit"
        let offsetX = max(Int(offset.x), 0)
        let offsetY = max(Int(offset.y), 0)
        blitEncoder.copy(
            from: from,
            sourceSlice: 0,
            sourceLevel: 0,
            sourceOrigin: MTLOrigin(x: offsetX, y: offsetY, z: 0),
            sourceSize: MTLSize(
                width: min(target.width, from.width - offsetX),
                height: min(target.height, from.height - offsetY),
                depth: 1
            ),
            to: target,
            destinationSlice: 0,
            destinationLevel: 0,
            destinationOrigin: MTLOrigin(x: 0, y: 0, z: 0)
        )
        if let fence {
            blitEncoder.updateFence(fence)
        }
        blitEncoder.endEncoding()
    }
}

extension matrix_float3x3 {
    fileprivate func scaledTranslation(_ rate: Float) -> Self {
        var result = self
        result[0][2] *= rate
        result[1][2] *= rate
        return result
    }
}
