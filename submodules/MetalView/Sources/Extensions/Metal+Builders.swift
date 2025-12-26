//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal

extension MTLDevice {
    public func makeRenderPipelineState(
        library: MetalLibrary,
        pixelFormat: MTLPixelFormat,
        isBlendingEnabled: Bool,
        sampleCount: Int = 1,
        label: String? = nil
    ) throws -> MTLRenderPipelineState {
        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = library.vertexFunc
        pipelineDescriptor.fragmentFunction = library.fragmentFunc
        pipelineDescriptor.rasterSampleCount = sampleCount
        pipelineDescriptor.colorAttachments[0].configure {
            $0.pixelFormat = pixelFormat
            if isBlendingEnabled {
                $0.isBlendingEnabled = true
                $0.sourceRGBBlendFactor = .sourceAlpha
                $0.destinationRGBBlendFactor = .sourceAlpha
                $0.sourceAlphaBlendFactor = .sourceAlpha
                $0.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            }
        }

        return try makeRenderPipelineState(descriptor: pipelineDescriptor)
    }
    
    public func makeUnformBuffer(
        framesCount: Int
    ) throws -> MTLBuffer {
        let name = "Uniforms"
        let uniformBuffer = try makeBuffer(
            length: MemoryLayout<MetalUniforms>.alignForMetal() * framesCount,
            options: MTLResourceOptions(rawValue: 0)
        ).get(elseThrow: MetalError.cantMakeBuffer(name: name))
        uniformBuffer.label = name
        
        return uniformBuffer
    }

    public func makeContextBuffer<CTX>(
        type: CTX.Type = CTX.self,
        framesCount: Int
    ) throws -> MTLBuffer {
        let name = "RendererContext"
        let uniformBuffer = try makeBuffer(
            length: MemoryLayout<CTX>.alignForMetal() * framesCount,
            options: MTLResourceOptions(rawValue: 0)
        ).get(elseThrow: MetalError.cantMakeBuffer(name: name))
        uniformBuffer.label = name
        
        return uniformBuffer
    }

    public func makeHeap(size: CGSize) throws -> MTLHeap {
        let descriptor = MTLHeapDescriptor()
        descriptor.size = Int(size.width * size.height) * 3
        descriptor.storageMode = .shared

        return try makeHeap(descriptor: descriptor)
            .get(elseThrow: MetalError.cantMakeHeap)
    }
}

extension MTLTextureDescriptor {
    public static func makeMultisampleTextureDescriptor(
        width: Int,
        height: Int,
        pixelFormat: MTLPixelFormat,
        sampleCount: Int
    ) -> MTLTextureDescriptor {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: pixelFormat,
            width: width,
            height: height,
            mipmapped: false
        )
        descriptor.textureType = sampleCount > 1 ? .type2DMultisample : .type2D
        descriptor.sampleCount = sampleCount
        descriptor.usage = [.renderTarget]
        descriptor.storageMode = .private
        return descriptor
    }

    public static func makeReadableTextureDescriptor(
        width: Int,
        height: Int,
        pixelFormat: MTLPixelFormat,
        storageMode: MTLStorageMode = .shared
    ) -> MTLTextureDescriptor {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: pixelFormat,
            width: width,
            height: height,
            mipmapped: false
        )
        descriptor.storageMode = storageMode
        descriptor.usage = [.renderTarget, .shaderRead]
        return descriptor
    }

    public static func makeWritableTextureDescriptor(
        width: Int,
        height: Int,
        pixelFormat: MTLPixelFormat,
        storageMode: MTLStorageMode = .shared
    ) -> MTLTextureDescriptor {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: pixelFormat,
            width: width,
            height: height,
            mipmapped: false
        )
        descriptor.storageMode = storageMode
        descriptor.usage = [.renderTarget, .shaderRead, .shaderWrite]
        return descriptor
    }
}

extension MTLRenderPassDescriptor {
    public static func makeMultisampleResolve(
        clearColor: MTLClearColor,
        msaaTexture: MTLTexture,
        resolveTexture: MTLTexture
    ) -> MTLRenderPassDescriptor {
        let passDescriptor = MTLRenderPassDescriptor()

        let shouldResolve = msaaTexture.sampleCount > 1
        passDescriptor.colorAttachments[0].configure {
            $0.loadAction = .clear
            $0.storeAction = shouldResolve ? .multisampleResolve : .store
            $0.clearColor = clearColor
            $0.texture = shouldResolve ? msaaTexture : resolveTexture
            $0.resolveTexture = shouldResolve ? resolveTexture : nil
        }

        return passDescriptor
    }

    public static func make(
        clearColor: MTLClearColor,
        texture: MTLTexture
    ) -> MTLRenderPassDescriptor {
        let passDescriptor = MTLRenderPassDescriptor()

        passDescriptor.colorAttachments[0].configure {
            $0.loadAction = .clear
            $0.storeAction = .store
            $0.clearColor = clearColor
            $0.texture = texture
        }

        return passDescriptor
    }

    public func update(storeAction: MTLStoreAction, texture: MTLTexture, resolveTexture: MTLTexture?) {
        colorAttachments[0].configure {
            $0.storeAction = storeAction
            $0.texture = texture
            $0.resolveTexture = resolveTexture
        }
    }
}
