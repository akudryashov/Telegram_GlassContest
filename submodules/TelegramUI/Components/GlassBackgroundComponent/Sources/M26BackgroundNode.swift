//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import AsyncDisplayKit
import Display
import MetalView

extension CGFloat {
    fileprivate static let additionalSpaceX: Self = 16.0
    fileprivate static let additionalSpaceY: Self = 16.0
}

@MainActor
final class M26BackgroundNode: ASDisplayNode, @preconcurrency GlassBackgroundNode {
    private let animator = GlassAnimator()
    private let prefferedFPS: Int
    private var validLayout: (size: CGSize, cornerRadius: CGFloat)?
    private var backgroundLayer: MetalLayer!
    private var displayLinkSub: SharedDisplayLinkDriverLink!

    private var _touch: CGPoint? = nil
    private var _cornerRadius: CGFloat = 0
    private var _color: UIColor = .clear
    private var allowedToRender: Bool {
        !isHidden && alpha > 0 && validLayout.isSome && view.window.isSome
    }

    init(
        parentLayerID: MetalSharedLayerID?,
        storageLayerID: MetalSharedLayerID?
    ) throws {
        let offscreenStack = try MetalStack.sharedBackgroundStack()

        self.prefferedFPS = offscreenStack.prefferedFPS
        super.init()
        let textureStorage: M26TextureStorage?
        if let storageLayerID {
            let storage = try M26TextureStorage(
                label: storageLayerID.rawValue,
                stack: offscreenStack
            )
            try MetalSharedTextures.repository.registerProvider(provider: storage, view: view, onLayer: storageLayerID)
            textureStorage = storage
        } else {
            textureStorage = nil
        }
        let encoderFactory = try M26BackgroundRenderEncoderFactory(
            stack: offscreenStack,
            parentLayerID: parentLayerID,
            textureStorage: textureStorage,
            viewContext: { [weak self] in
                guard let self else {
                    return M26BackgroundViewContext(
                        touch: nil,
                        offset: .zero,
                        color: .black,
                        cornerRadius: 0
                    )
                }
                guard let parentLayerID, let parentView = MetalSharedTextures.view(onLayer: parentLayerID) else {
                    return M26BackgroundViewContext(
                        touch: _touch,
                        offset: .zero,
                        color: _color,
                        cornerRadius: _cornerRadius
                    )
                }
                return M26BackgroundViewContext(
                    touch: _touch,
                    offset: view.convert(backgroundLayer.bounds.origin, to: parentView),
                    color: _color,
                    cornerRadius: _cornerRadius
                )
            }
        )
        let redrawSignal = DefaultMetalSignal<TimeInterval>()
        backgroundLayer = try MetalLayer(
            stack: offscreenStack,
            redrawSignal: redrawSignal.eraseToAnyPublisher(),
            logger: .shared,
            encoderFactory: encoderFactory,
            additionalSpace: .fixed(
                dx: .additionalSpaceX,
                dy: .additionalSpaceY
            ),
            modifyContext: { [animator] time, context in
                animator.modify(time: Float(time), context: &context)
            }
        )
        backgroundColor = .clear
        view.layer.addSublayer(backgroundLayer)

        let tickDuration = TimeInterval.frames(1, fps: prefferedFPS)
        displayLinkSub = SharedDisplayLinkDriver.shared.add(
            framesPerSecond: .fps(prefferedFPS)
        ) { [unowned self] _ in
            guard allowedToRender else { return }
            redrawSignal.send(tickDuration)
        }
        displayLinkSub.isPaused = true
    }

    deinit {
        displayLinkSub?.invalidate()
    }

    // TODO: stop redraw on hidden state
    func update(
        size: CGSize,
        cornerRadius: CGFloat,
        transition: Display.ContainedViewLayoutTransition,
        beginWithCurrentState _: Bool
    ) {
        _cornerRadius = cornerRadius
        guard size != validLayout?.size, cornerRadius != validLayout?.cornerRadius else {
            if size.equalTo(.zero) {
                validLayout = nil
            }
            return
        }
        validLayout = (size: size, cornerRadius: cornerRadius)
        view.frame = CGRect(origin: .zero, size: size)
        backgroundLayer.frame = view.bounds
        transition.updateFrame(layer: backgroundLayer, frame: view.bounds)

        if let displayLinkSub, displayLinkSub.isPaused {
            displayLinkSub.isPaused = false
        }
    }

    func update(touchX: CGFloat?) {
        let touchStateChanged = _touch.isSome != touchX.isSome
        _touch = touchX.map { CGPoint(x: $0, y: 0) }
        guard touchStateChanged else { return }
        if touchX.isSome {
            animator.append(.scale(1.03, duration: 0.25), interrupt: true)
        } else {
            animator.append(.identity(duration: 0.25), interrupt: true)
        }
    }

    func updateColor(
        color _: UIColor,
        isDark: Bool,
        enableBlur _: Bool?,
        enableSaturation _: Bool?,
        forceKeepBlur _: Bool,
        transition: Display.ContainedViewLayoutTransition
    ) {
        _color = (isDark ? UIColor.black : UIColor.white).withAlphaComponent(0.7)
    }
}

extension MetalStack {
    private static var shared: MetalStack?

    fileprivate static func sharedBackgroundStack() throws -> MetalStack {
        if let shared {
            return shared
        }
        let stack = try MetalStack()
        shared = stack
        return stack
    }
}

