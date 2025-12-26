//
//  Created by qubasta on 22.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Metal

public protocol TextureProvider {
    func textureBox(atIndex: Int) -> TextureBox
}
