//
//  Created by qubasta on 06.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Foundation

extension TimeInterval {
    public static func frames(_ frames: Int, fps: Int = 60) -> Self {
        Double(frames) / Double(fps)
    }
}
