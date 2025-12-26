//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal

public struct RenderContextBuffer<CTX> {
    public let context: CTX
    public let buffer: MTLBuffer
    
    public init(context: CTX, buffer: MTLBuffer) {
        self.context = context
        self.buffer = buffer
    }

    public var offset: Int {
        MemoryLayout<CTX>.alignForMetal()
    }

    public func update(frame: Int) {
        buffer.update(context, frame)
    }
}
