//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import AsyncDisplayKit
import Display
import Foundation
import UIKit

protocol GlassBackgroundNode: ASDisplayNode {
    func update(
        size: CGSize,
        cornerRadius: CGFloat,
        transition: ContainedViewLayoutTransition,
        beginWithCurrentState: Bool
    )

    func updateColor(
        color: UIColor,
        isDark: Bool,
        enableBlur: Bool?,
        enableSaturation: Bool?,
        forceKeepBlur: Bool,
        transition: ContainedViewLayoutTransition
    )

    func update(touchX: CGFloat?)
}

extension NavigationBackgroundNode: GlassBackgroundNode {
    func update(touchX _: CGFloat?) {}
}
