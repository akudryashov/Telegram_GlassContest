//
//  Created by qubasta on 07.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import simd
import UIKit

public protocol MetalFunction {
    func modify(time: simd_float1, context: inout MetalBaseContext) -> Bool
}

private func easeInOut(
    time t: simd_float1,
    from: matrix_float3x3,
    to: matrix_float3x3
) -> matrix_float3x3 {
    if t >= 1.0 {
        return to
    } else if t < 0.5 {
        return from + (to - from) * 2 * t * t
    } else {
        return to - 2 * pow(1 - t, 2) * (to - from)
    }
}

public struct AffineFunction: MetalFunction {
    let start: simd_float1
    let from: matrix_float3x3
    let to: matrix_float3x3
    let duration: simd_float1

    public init(
        start: simd_float1,
        from: matrix_float3x3,
        to: matrix_float3x3,
        duration: simd_float1? = nil,
        speed: simd_float1 = 1.0
    ) {
        self.start = start
        self.from = from
        self.to = to

        self.duration = (duration ?? (to - from).magnitude) / speed
    }

    public func modify(time: simd_float1, context: inout MetalBaseContext) -> Bool {
        let t = (time - start) / duration
        if t >= 1.0 || t.isNaN {
            context.transform = to
            return true
        }

        let current = easeInOut(time: t, from: from, to: to)
        context.transform = current
        return false
    }
}

extension matrix_float3x3 {
    fileprivate var magnitude: Float {
        min(max(abs(self[0][0]), abs(self[0][2]) / Float(UIScreen.main.bounds.width)), 0.2)
    }
}
