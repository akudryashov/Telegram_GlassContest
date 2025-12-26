//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import QuartzCore
import Metal

public final class StrongBox<Ref> {
    public var value: Ref?
    public var fence: MTLFence?

    public init(value: Ref? = nil, fence: MTLFence? = nil) {
        self.value = value
        self.fence = fence
    }
}

public typealias DrawableBox = StrongBox<CAMetalDrawable>
public typealias TextureBox = StrongBox<MTLTexture>

extension TextureBox {
    public func shouldUpdate(width: Int, height: Int) -> Bool {
        value.isNone || width != value?.width || height != value?.height
    }
}
