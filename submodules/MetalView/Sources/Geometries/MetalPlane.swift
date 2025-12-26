//
//  Created by qubasta on 05.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Metal
import simd

extension MTLDevice {
    public func makePlane(
        name: String = "Plane"
    ) throws -> MetalPlane {
        try MetalPlane(
            device: self,
            name: name
        )
    }
}

public struct MetalPlane: MetalGeometry {
    public let vertices: MTLBuffer
    public let indices: MTLBuffer

    public init(
        device: MTLDevice,
        name prefix: String
    ) throws {
        vertices = try device.makeVertices(prefix)
        indices = try device.makeIndices(prefix)
    }
}

extension MTLDevice {
    fileprivate func makeVertices(
        _ prefix: String
    ) throws -> MTLBuffer {
        let name = "\(prefix)_Vertices"
        let vertices = [
            MetalVertex(position: vector_float4(-1, -1, 1, 1)),
            MetalVertex(position: vector_float4(-1, 1, 1, 1)),
            MetalVertex(position: vector_float4(1, -1, 1, 1)),
            MetalVertex(position: vector_float4(1, 1, 1, 1)),
        ]
        let vertexBuffer = try makeBuffer(
            bytes: vertices,
            length: MemoryLayout<MetalVertex>.size * vertices.count,
            options: MTLResourceOptions(rawValue: 0)
        ).get(elseThrow: MetalError.cantMakeBuffer(name: name))
        vertexBuffer.label = name

        return vertexBuffer
    }

    fileprivate func makeIndices(
        _ prefix: String
    ) throws -> MTLBuffer {
        let name = "\(prefix)_Indices"
        let indices: [MetalIndex] = [
            0, 3, 1,
            2, 3, 0,
        ]
        let indexBuffer = try makeBuffer(
            bytes: indices,
            length: MemoryLayout<MetalIndex>.size * indices.count,
            options: MTLResourceOptions(rawValue: 0)
        ).get(elseThrow: MetalError.cantMakeBuffer(name: name))
        indexBuffer.label = name

        return indexBuffer
    }
}
