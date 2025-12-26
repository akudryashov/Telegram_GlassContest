//
//  Created by qubasta on 19.02.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Foundation

public enum MetalError: Swift.Error {
    case cantMakeNextDrawable
    case cantMakeSystemDevice
    case cantMakeBuffer(name: String)
    case cantMakeTexture
    case cantMakeCommandQueue
    case cantMakeCommandBuffer
    case cantMakeRenderEncoder
    case cantMakeBlitEncoder
    case cantMakeComputeEncoder
    case cantMakeHeap
    case cantMakeFence
    case cantMakeFunc
}

public enum MetalEncoderError: Swift.Error {
    case missingResources
}
