//
//  Created by qubasta on 07.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal
import UIKit

public struct MetalStack {
    fileprivate static var sharedQueue: MTLCommandQueue?

    public let clearColor: MTLClearColor
    public let pixelFormat: MTLPixelFormat
    public let framesCount: Int
    public let device: MTLDevice
    public let commandQueue: MTLCommandQueue
    public let sampleCount: Int
    public let superSamplingRate: Int
    public let prefferedFPS: Int

    public init(
        framesCount: Int = 3,
        pixelFormat: MTLPixelFormat = .bgra8Unorm,
        clearColor: MTLClearColor = .init(red: 0, green: 0, blue: 0, alpha: 0),
        prefferedSampleCount: Int = 1,
        prefferedFPS: Int = 60,
        superSamplingRate: Int = max(Int(UIScreen.main.scale), 1),
        logger: MetalLogger? = .shared,
        useSharedQueue: Bool = true
    ) throws {
        let device = try MetalDevice.makeSystemDefault()
        self.device = device
        self.prefferedFPS = prefferedFPS
        commandQueue = try useSharedQueue
            ? device.makeSharedQueue()
            : device.makeCommandQueue().get(elseThrow: MetalError.cantMakeCommandQueue)
        self.framesCount = framesCount
        self.pixelFormat = pixelFormat
        self.clearColor = clearColor
        self.sampleCount = min(device.maxSampleCount(), prefferedSampleCount)
        self.superSamplingRate = superSamplingRate
        logger?.debug("[MetalStack] render sample count: \(sampleCount), supersampling: \(superSamplingRate)")
    }
}

extension MTLDevice {
    func maxSampleCount() -> Int {
        for sampleCount in [8,4,2] {
            if supportsTextureSampleCount(sampleCount) {
                return sampleCount
            }
        }
        return 1
    }

    func makeSharedQueue() throws -> MTLCommandQueue {
        if let sharedQueue = MetalStack.sharedQueue {
            return sharedQueue
        }

        let queue = try makeCommandQueue().get(elseThrow: MetalError.cantMakeCommandQueue)
        MetalStack.sharedQueue = queue
        return queue
    }
}
