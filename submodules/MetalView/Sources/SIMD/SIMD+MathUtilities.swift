//
//  Created by qubasta on 19.02.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import simd

public func matrix_float4x4_translation(
    _ translation: vector_float3
) -> matrix_float4x4 {
    matrix_float4x4(
        vector_float4(1, 0, 0, 0),
        vector_float4(0, 1, 0, 0),
        vector_float4(0, 0, 1, 0),
        vector_float4(translation.x, translation.y, translation.z, 1)
    )
}

public func matrix_float4x4_perspective(
    aspect: Float,
    fovy: Float,
    near: Float,
    far: Float
) -> matrix_float4x4 {
    let yScale = 1 / tan(fovy * 0.5)
    let xScale = yScale / aspect
    let zRange = far - near
    let zScale = -(far + near) / zRange
    let wzScale = -2 * far * near / zRange

    return matrix_float4x4(
        vector_float4(xScale, 0, 0, 0),
        vector_float4(0, yScale, 0, 0),
        vector_float4(0, 0, zScale, -1),
        vector_float4(0, 0, wzScale, 0)
    )
}

public func matrix_float3x3_affine(
    xScale: Float = 1.0,
    yScale: Float = 1.0,
    xTranslate: Float = 0.0,
    yTranslate: Float = 0.0
) -> matrix_float3x3 {
    matrix_float3x3(
        vector_float3(xScale, 0, xTranslate),
        vector_float3(0, yScale, yTranslate),
        vector_float3(0, 0, 1)
    )
}

public func matrix_float4x4_scale(
    xScale: Float = 1.0,
    yScale: Float = 1.0,
    zScale: Float = 1.0,
    wScale: Float = 1.0
) -> matrix_float4x4 {
    matrix_float4x4(
        vector_float4(xScale, 0, 0, 0),
        vector_float4(0, yScale, 0, 0),
        vector_float4(0, 0, zScale, 0),
        vector_float4(0, 0, 0, wScale)
    )
}
