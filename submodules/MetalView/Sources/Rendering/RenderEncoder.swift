//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import simd
import Foundation
import Metal

public protocol RenderEncoder: Sendable {
    @MainActor
    func encode(
        frameIndex: Int,
        commandBuffer: MTLCommandBuffer
    ) throws
}
