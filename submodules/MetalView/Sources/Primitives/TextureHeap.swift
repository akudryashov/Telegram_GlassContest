//
//  Created by qubasta on 13.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal

public final class TextureHeap {
    private let device: MTLDevice
    private let textureCount: Int
    private let pixelFormat: MTLPixelFormat

    private var heap: MTLHeap?
    private var currentSize: CGSize = .zero

    public init(
        device: MTLDevice,
        textureCount: Int,
        pixelFormat: MTLPixelFormat
    ) {
        self.device = device
        self.textureCount = textureCount
        self.pixelFormat = pixelFormat
    }

    private func updateHeapIfNeeded(width: Int, height: Int) throws {
        let nextSize = CGSize(width: width, height: height)
        guard currentSize != nextSize else { return }

        let desc = MTLHeapDescriptor()
        desc.storageMode = .shared
        let tDesc = MTLTextureDescriptor.makeReadableTextureDescriptor(
            width: width,
            height: height,
            pixelFormat: pixelFormat
        )
        let sizeAndAlign = device.heapTextureSizeAndAlign(descriptor: tDesc)
        desc.size = sizeAndAlign.size * textureCount
        heap = try device.makeHeap(descriptor: desc)
            .get(elseThrow: MetalError.cantMakeHeap)
        currentSize = nextSize
    }

    public func makeTexure(width: Int, height: Int) throws -> MTLTexture {
        try updateHeapIfNeeded(width: width, height: height)
        return try (heap?.makeTexture(
            descriptor: .makeReadableTextureDescriptor(
                width: width,
                height: height,
                pixelFormat: pixelFormat,
                storageMode: heap!.storageMode
            )))
            .get(elseThrow: MetalError.cantMakeTexture)
    }
}
