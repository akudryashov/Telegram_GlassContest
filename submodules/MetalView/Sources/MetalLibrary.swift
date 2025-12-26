//
//  Created by qubasta on 05.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import Foundation
import Metal

public struct MetalLibrary {
    private let vertexMainName: String
    private let fragmentMainName: String

    public let systemLibrary: MTLLibrary

    var vertexFunc: MTLFunction? {
        systemLibrary.makeFunction(name: vertexMainName)
    }

    var fragmentFunc: MTLFunction? {
        systemLibrary.makeFunction(name: fragmentMainName)
    }

    public init(
        library: MTLLibrary,
        vertexMainName: String,
        fragmentMainName: String
    ) {
        self.systemLibrary = library
        self.vertexMainName = vertexMainName
        self.fragmentMainName = fragmentMainName
    }
}
