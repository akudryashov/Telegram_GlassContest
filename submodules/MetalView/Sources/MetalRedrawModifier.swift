//
//  Created by qubasta on 05.06.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import SwiftUI

public struct MetalRedrawModifier {
    private final class Target {
        let signal: DefaultMetalSignal<TimeInterval>

        init(signal: DefaultMetalSignal<TimeInterval>) {
            self.signal = signal
        }

        @objc
        func redraw(_ displayLink: CADisplayLink) {
            signal.send(displayLink.duration)
        }
    }

    private let displayLinkTarget: Target
    @ResettableLazy private var displayLink: CADisplayLink

    public init(
        signal: DefaultMetalSignal<TimeInterval>,
        fps: Int = 60
    ) {
        let displayLinkTarget = Target(signal: signal)
        self.displayLinkTarget = displayLinkTarget
        _displayLink = ResettableLazy {
            let displayLink = CADisplayLink(
                target: displayLinkTarget,
                selector: #selector(Target.redraw(_:))
            )
            displayLink.preferredFramesPerSecond = max(fps, 1)
            displayLink.add(to: .main, forMode: .common)

            return displayLink
        }
    }

    public func startIfNeeded() {
        _ = displayLink
    }

    public func invalidate() {
        displayLink.invalidate()
        _displayLink.reset()
    }
}
