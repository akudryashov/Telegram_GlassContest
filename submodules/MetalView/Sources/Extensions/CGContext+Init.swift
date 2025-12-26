//
//  Created by qubasta on 21.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import CoreGraphics

extension CGContext {
    public static func make(size: CGSize) -> CGContext? {
        CGContext(
            data: nil,
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: Int(size.width) * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
    }
}
