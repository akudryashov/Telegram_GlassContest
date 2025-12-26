//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Foundation
import UIKit
import simd

extension CGSize {
    public var simd: vector_float2 {
        vector_float2(Float(width), Float(height))
    }
}

extension CGPoint {
    public var simd: vector_float2 {
        vector_float2(Float(x), Float(y))
    }
}

extension UIColor {
    public var simd: vector_float4 {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        self.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        return vector_float4(Float(red), Float(green), Float(blue), Float(alpha))
    }
}
