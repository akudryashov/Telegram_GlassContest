//
//  Created by qubasta on 09.12.2025.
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

struct M26BackgroundViewContext: Sendable {
    let touch: CGPoint?
    let offset: CGPoint
    let color: UIColor
    let cornerRadius: CGFloat
}

struct M26BackgroundMetalContext: Sendable {
    let size: vector_float2
    let deltaSize: vector_float2
    let transform: matrix_float3x3
    let touch: vector_float2
    let color: vector_float4
    let cornerRadius: Float
}

struct M26BackgroundRenderEncoderFactory: RenderEncoderFactory {
    let stack: MetalStack
    let renderPipelineState: MTLRenderPipelineState
    let passPipelineState: MTLRenderPipelineState
    let plane: MetalPlane
    let uniformBuffer: MTLBuffer
    let contextBuffer: MTLBuffer
    let viewContext: @Sendable @MainActor () -> M26BackgroundViewContext
    let parentLayerID: MetalSharedLayerID?
    let textureStorage: M26TextureStorage?

    init(
        stack: MetalStack,
        parentLayerID: MetalSharedLayerID?,
        textureStorage: M26TextureStorage?,
        viewContext: @Sendable @MainActor @escaping () -> M26BackgroundViewContext,
    ) throws {
        self.stack = stack
        self.textureStorage = textureStorage
        let bundle = try Bundle(for: M26BackgroundNode.self).childBundle(named: "GlassUIBundle")
        let systemLibrary = try stack.device.makeDefaultLibrary(bundle: bundle)
        self.renderPipelineState = try stack.device.makeRenderPipelineState(
            library: MetalLibrary(
                library: systemLibrary,
                vertexMainName: "vertex_main",
                fragmentMainName: "fragment_background"
            ),
            pixelFormat: stack.pixelFormat,
            isBlendingEnabled: true,
            sampleCount: stack.sampleCount,
            label: "OffscreenRenderBackground"
        )
        self.passPipelineState = try stack.device.makeRenderPipelineState(
            library: MetalLibrary(
                library: systemLibrary,
                vertexMainName: "vertex_pass",
                fragmentMainName: "fragment_pass_texture"
            ),
            pixelFormat: stack.pixelFormat,
            isBlendingEnabled: true,
            label: "PassRenderBackgground"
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
        self.parentLayerID = parentLayerID
    }

    @MainActor
    func makeEncoders(
        makeDrawable: @MainActor @Sendable @escaping () -> (any CAMetalDrawable)?,
        context: MetalBaseContext
    ) -> [RenderEncoder] {
        return [
            BackgroundRenderEncoder(
                baseContext: context,
                viewContext: viewContext(),
                contextBuffer: contextBuffer,
                uniformBuffer: uniformBuffer,
                plane: plane,
                renderPipelineState: renderPipelineState,
                passPipelineState: passPipelineState,
                device: stack.device,
                clearColor: stack.clearColor,
                pixelFormat: stack.pixelFormat,
                sampleCount: stack.sampleCount,
                framesCount: stack.framesCount,
                superSamplingRate: stack.superSamplingRate,
                makeDrawable: makeDrawable,
                parentLayerID: parentLayerID,
                textureStorage: textureStorage
            )
        ]
    }
}

private struct BackgroundRenderEncoder: RenderEncoder {
    let baseContext: MetalBaseContext
    let viewContext: M26BackgroundViewContext
    let contextBuffer: MTLBuffer
    let uniformBuffer: MTLBuffer
    let plane: MetalPlane

    let renderPipelineState: MTLRenderPipelineState
    let passPipelineState: MTLRenderPipelineState
    let device: MTLDevice
    let clearColor: MTLClearColor
    let pixelFormat: MTLPixelFormat
    let sampleCount: Int
    let framesCount: Int
    let superSamplingRate: Int
    let makeDrawable: @MainActor @Sendable () -> (any CAMetalDrawable)?
    let parentLayerID: MetalSharedLayerID?
    let textureStorage: M26TextureStorage?

    @MainActor
    func encode(
        frameIndex: Int,
        commandBuffer: MTLCommandBuffer
    ) throws {
        let layerTexture = parentLayerID.flatMap { MetalSharedTextures.provider(onLayer: $0) }?.textureBox(atIndex: frameIndex).value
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
        let resolveTexture = device.makeTexture(descriptor: .makeReadableTextureDescriptor(
            width: width,
            height: height,
            pixelFormat: pixelFormat
        ))
        guard let msaaTexture, let resolveTexture else {
            throw MetalEncoderError.missingResources
        }
        let renderableContext = RenderContextBuffer(
            context: makeBackgroundContext(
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

        let croppedParentLayer = try device.makeTexture(descriptor: .makeReadableTextureDescriptor(
            width: Int(width / superSamplingRate),
            height: Int(height / superSamplingRate),
            pixelFormat: layerTexture?.pixelFormat ?? pixelFormat
        )).get(elseThrow: MetalError.cantMakeTexture)

        let offset = viewContext.offset
        if let layerTexture,
           CGFloat(layerTexture.width) - offset.x > 0,
           CGFloat(layerTexture.height) - offset.y > 0
        {
            let blitEncoder = try commandBuffer.makeBlitCommandEncoder()
                .get(elseThrow: MetalError.cantMakeBlitEncoder)
            try encodeCopyCommand(
                blitEncoder,
                from: layerTexture,
                target: croppedParentLayer,
                offset: offset
            )
        } else {
            throw MetalError.cantMakeTexture
        }

        let renderPassDescriptor = MTLRenderPassDescriptor.makeMultisampleResolve(
            clearColor: clearColor,
            msaaTexture: msaaTexture,
            resolveTexture: resolveTexture
        )
        do {
            let renderEncoder = try commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)
                .get(elseThrow: MetalError.cantMakeRenderEncoder)
            try encodeRender(
                renderEncoder,
                croppedLayer: croppedParentLayer,
                renderableContext: renderableContext,
                index: frameIndex
            )
        }
        do {
            renderPassDescriptor.update(
                storeAction: .store,
                texture: drawable.texture,
                resolveTexture: nil
            )
            let passRenderEncoder = try commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)
                .get(elseThrow: MetalError.cantMakeRenderEncoder)
            try encodePassRender(passRenderEncoder, passedTexture: resolveTexture)
        }
        if let textureStorage {
            textureStorage.updateTexturesIfNeeded(width: resolveTexture.width, height: resolveTexture.height)
            let copyTextureBox = textureStorage.textureBox(atIndex: frameIndex)
            if let copyTexture = copyTextureBox.value {
                let blitEncoder = try commandBuffer.makeBlitCommandEncoder()
                    .get(elseThrow: MetalError.cantMakeBlitEncoder)
                blitEncoder.label = "Copy to storage background"
                try encodeCopyCommand(
                    blitEncoder,
                    from: resolveTexture,
                    target: copyTexture,
                    fence: copyTextureBox.fence
                )
            }
        }
        commandBuffer.present(drawable)
    }
    
    private func makeBackgroundContext(
        baseContext: MetalBaseContext,
        viewContext: M26BackgroundViewContext
    ) -> M26BackgroundMetalContext {
        let scale = CGFloat(superSamplingRate)
        return M26BackgroundMetalContext(
            size: baseContext.size,
            deltaSize: baseContext.deltaSize,
            transform: baseContext.transform,
            touch: (viewContext.touch?.scaled(scale)).map { $0.simd } ?? vector_float2(x: -1, y: -1),
            color: viewContext.color.simd,
            cornerRadius: Float(viewContext.cornerRadius * scale)
        )
    }

    private func encodeRender(
        _ renderEncoder: MTLRenderCommandEncoder,
        croppedLayer: MTLTexture,
        renderableContext: RenderContextBuffer<M26BackgroundMetalContext>,
        index: Int
    ) throws {
        renderEncoder.label = "BackgroundRenderResolve"

        renderEncoder.setRenderPipelineState(renderPipelineState)
        renderEncoder.setVertexBuffer(plane.vertices, offset: 0, index: 0)
        renderEncoder.setVertexBuffer(uniformBuffer, offset: MemoryLayout<MetalUniforms>.alignForMetal() * index, index: 1)

        renderEncoder.setFragmentBuffer(
            renderableContext.buffer,
            offset: renderableContext.offset * index,
            index: 0
        )
        renderEncoder.setFragmentTexture(croppedLayer, index: 0)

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
        blitEncoder.label = "BackgroundCopyBlit"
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

    private func encodePassRender(
        _ passRenderEncoder: MTLRenderCommandEncoder,
        passedTexture: MTLTexture
    ) throws {
        passRenderEncoder.label = "BackgroundPassRender"
        passRenderEncoder.setRenderPipelineState(passPipelineState)
        passRenderEncoder.setFragmentTexture(passedTexture, index: 0)
        passRenderEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
        passRenderEncoder.endEncoding()
    }
}

