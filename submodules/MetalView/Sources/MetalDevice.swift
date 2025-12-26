//
//  Created by qubasta on 05.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Metal

public enum MetalDevice {
    public static let defaultAlignment = 256

    public static func makeSystemDefault() throws -> MTLDevice {
        try MTLCreateSystemDefaultDevice()
            .get(elseThrow: MetalError.cantMakeSystemDevice)
    }
}
