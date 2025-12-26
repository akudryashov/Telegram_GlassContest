//
//  Created by qubasta on 19.02.2024.
//  Copyright © 2025 qubasta. All rights reserved.
//

import MetalKit
import simd
import UIKit
import Combine

@MainActor
public final class MetalLayer: CAMetalLayer {
    @frozen
    public enum AdditionalSpace {
        case scaled(x: CGFloat, y: CGFloat)
        case fixed(dx: CGFloat, dy: CGFloat)

        func delta(size: CGSize) -> CGSize {
            switch self {
            case let .scaled(x, y):
                CGSize(
                    width: size.width * x,
                    height: size.height * y
                )
            case let .fixed(dx, dy):
                CGSize(
                    width: dx,
                    height: dy
                )
            }
        }
    }

    private let encoderFactory: RenderEncoderFactory
    private let supersamplingRate: CGFloat
    private let prefferedFrameDuration: TimeInterval
    private let redrawSignal: MetalSignal<TimeInterval>
    private let logger: MetalLogger?
    private let modifyContext: (TimeInterval, inout MetalBaseContext) -> Void
    private let additionalSpace: AdditionalSpace
    private var state = MetalBaseContext(
        size: .zero,
        deltaSize: .zero,
        transform: matrix_identity_float3x3,
    )
    private var time: TimeInterval = .zero
    private var renderer: MetalRenderer!
    private var redrawSubscription: Cancellable?

    override public var frame: CGRect {
        didSet {
            let scale = CGAffineTransform(scaleX: supersamplingRate, y: supersamplingRate)
            let size = frame.size
            guard drawableSize != size.applying(scale) else { return }

            let delta = additionalSpace.delta(size: size)
            bounds = CGRect(origin: .zero, size: size)
                .insetBy(dx: -delta.width, dy: -delta.height)
            drawableSize = bounds.size
                .applying(scale)
            state.size = drawableSize.simd
            state.deltaSize = delta.applying(scale).simd
        }
    }

    public init(
        stack: MetalStack,
        redrawSignal: MetalSignal<TimeInterval>,
        logger: MetalLogger?,
        encoderFactory: RenderEncoderFactory,
        additionalSpace: AdditionalSpace = .fixed(dx: 0, dy: 0),
        isBlendingEnabled: Bool = true,
        debugBounds: Bool = false,
        modifyContext: @escaping (TimeInterval, inout MetalBaseContext) -> Void = { _, _ in }
    ) throws {
        self.redrawSignal = redrawSignal
        self.logger = logger
        self.modifyContext = modifyContext
        self.additionalSpace = additionalSpace
        self.encoderFactory = encoderFactory
        self.supersamplingRate = CGFloat(stack.superSamplingRate)
        self.prefferedFrameDuration = 1.0 / Double(stack.prefferedFPS)
        super.init()

        self.device = stack.device
        pixelFormat = stack.pixelFormat
        isOpaque = !isBlendingEnabled

        renderer = try MetalRenderer(stack: stack)
        if debugBounds {
            borderColor = UIColor.randomColor().cgColor
            borderWidth = 1
        }

        redrawSubscription = redrawSignal.sink { [unowned self] in
            time += $0
            redraw()
        }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc
    private func redraw() {
        modifyContext(time, &state)
        let encoders = encoderFactory.makeEncoders(
            makeDrawable: { [weak self] in self?.nextDrawable() },
            context: state
        )

        for encoder in encoders {
            let startTime = CACurrentMediaTime()
            renderer.enqueueEncoder(encoder)
            let frameDuration = CACurrentMediaTime() - startTime

            if frameDuration > prefferedFrameDuration {
                logger?.warn("Frame lag: \(frameDuration), expected: \(prefferedFrameDuration)")
            }
        }
    }
}


extension CALayer {
    fileprivate var addressId: Int {
        Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())
    }
}
