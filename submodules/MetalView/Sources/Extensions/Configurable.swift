//
//  Created by qubasta on 06.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal

protocol Configurable {}

extension Configurable {
    @discardableResult
    public func configure(
        _ block: (inout Self) throws -> Void
    ) rethrows -> Self {
        var obj = self
        try block(&obj)
        return obj
    }
}

extension MTLRenderPipelineColorAttachmentDescriptor: Configurable {}
extension MTLRenderPassColorAttachmentDescriptor: Configurable {}
extension MTLRenderPassDepthAttachmentDescriptor: Configurable {}
