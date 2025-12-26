//
//  Created by qubasta on 09.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal
import QuartzCore

public protocol RenderEncoderFactory {
    @MainActor
    func makeEncoders(
        makeDrawable: @MainActor @Sendable @escaping () -> CAMetalDrawable?,
        context: MetalBaseContext
    ) -> [RenderEncoder]
}
