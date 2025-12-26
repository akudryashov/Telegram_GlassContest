//
//  Created by qubasta on 05.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import simd
import Foundation

public struct MetalBaseContext {
    public var size: vector_float2
    public var deltaSize: vector_float2
    public var transform: matrix_float3x3

    public init(
        size: vector_float2,
        deltaSize: vector_float2,
        transform: matrix_float3x3
    ) {
        self.size = size
        self.deltaSize = deltaSize
        self.transform = transform
    }
}

extension MetalBaseContext {
    var cgSize: CGSize {
        CGSize(
            width: CGFloat(size[0]),
            height: CGFloat(size[1])
        )
    }
}
