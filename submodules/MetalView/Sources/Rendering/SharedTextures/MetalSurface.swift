//
//  Created by qubasta on 23.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//

import IOSurface
import Metal
import CoreImage

public struct MetalSurface {
    public let id = UUID()
    public let width: Int
    public let height: Int
    public let ioSurface: IOSurface
    public let texture: MTLTexture

    public init?(device: MTLDevice, width: Int, height: Int) {
        self.width = width
        self.height = height

        let ioSurfaceProperties: [String: Any] = [
            kIOSurfaceWidth as String: width,
            kIOSurfaceHeight as String: height,
            kIOSurfaceBytesPerElement as String: 4,
            kIOSurfacePixelFormat as String: kCVPixelFormatType_32BGRA
        ]
        guard let ioSurface = IOSurfaceCreate(ioSurfaceProperties as CFDictionary) else {
            return nil
        }
        self.ioSurface = ioSurface

        let textureDescriptor = MTLTextureDescriptor.makeReadableTextureDescriptor(
            width: width,
            height: height,
            pixelFormat: .bgra8Unorm
        )
        guard let texture = device.makeTexture(descriptor: textureDescriptor, iosurface: ioSurface, plane: 0) else {
            return nil
        }
        self.texture = texture
    }
}
