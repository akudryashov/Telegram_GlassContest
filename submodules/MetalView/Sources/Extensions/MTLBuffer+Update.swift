//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal
import simd

extension MTLBuffer {
    public func update<CTX>(_ context: CTX, _ offsetIndex: Int) {
        _ = withUnsafePointer(to: context) { pointer in
            memcpy(
                contents() + MemoryLayout<CTX>.alignForMetal() * offsetIndex,
                pointer,
                MemoryLayout<CTX>.size(ofValue: context)
            )
        }
    }

    public func uniformUpdate(
        atIndex index: Int,
        width: Int,
        height: Int,
        modelMatrix: float4x4 = matrix_identity_float4x4
    ) {
        let cameraTranslation = vector_float3(0, 0, -5)
        let viewMatrix = matrix_float4x4_translation(cameraTranslation)

        let projectionMatrix = matrix_float4x4_perspective(
            aspect: min(Float(width) / Float(height), 1),
            fovy: 75,
            near: 0.1,
            far: 1_000
        )

        /* Перемножение матриц (некоммутативно) Projection * View * Model */
        let uniforms = MetalUniforms(
            modelViewProjectionMatrix: matrix_multiply(
                projectionMatrix, matrix_multiply(viewMatrix, modelMatrix)
            )
        )
        update(uniforms, index)
    }
}
