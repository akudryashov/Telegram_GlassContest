//
//  Created by qubasta on 05.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Metal

protocol MetalGeometry {
    var vertices: MTLBuffer { get }
    var indices: MTLBuffer { get }
}
