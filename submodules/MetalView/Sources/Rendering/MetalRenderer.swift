//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Metal
import QuartzCore
import simd

@MainActor
public final class MetalRenderer {
    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let semaphore: DispatchSemaphore
    private let framesCount: Int
    private var frameIndex = 0

    public init(
        stack: MetalStack
    ) throws {
        self.device = stack.device
        self.framesCount = stack.framesCount
        commandQueue = stack.commandQueue
        semaphore = DispatchSemaphore(value: framesCount)
    }

    public func enqueueEncoder(
        _ encoder: RenderEncoder
    ) {
        semaphore.wait()
        let currentIndex = frameIndex
        frameIndex = (frameIndex + 1) % framesCount
        autoreleasepool {
            do {
                let commandBuffer = try commandQueue.makeCommandBuffer()
                    .get(elseThrow: MetalError.cantMakeCommandBuffer)
                
                try encoder.encode(
                    frameIndex: currentIndex,
                    commandBuffer: commandBuffer
                )
                
                commandBuffer.addCompletedHandler { [semaphore] buffer in
                    semaphore.signal()
                }
                commandBuffer.commit()
            } catch {
                semaphore.signal()
            }
        }
    }
}
