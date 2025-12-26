//
//  Created by qubasta on 13.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Foundation

extension MemoryLayout {
    /// usage: MemoryLayout<SomeBuffer>.alignForMetal() * index
    public static func alignForMetal(
        count: Int = size,
        alignment: Int = MetalDevice.defaultAlignment
    ) -> Int {
        ((count + alignment - 1) / alignment) * alignment
    }
}
