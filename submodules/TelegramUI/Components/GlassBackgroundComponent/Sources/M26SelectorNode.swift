//
//  Created by qubasta on 26.12.2025.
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
public final class M26SelectorNode: ASDisplayNode {
    private let animator = GlassAnimator()
    private let prefferedFPS: Int
    private var validSize: CGSize?
    private var selectorCanvasLayer: MetalLayer!
    private var displayLinkSub: SharedDisplayLinkDriverLink!

    private var _isLifted: Bool = false
    private var _selectorSize: CGSize = .zero
    private var _color: UIColor = .clear
    private var allowedToRender: Bool {
        !isHidden && alpha > 0 && validSize.isSome && view.window.isSome
    }

    public init(
        backgroundLayerID: MetalSharedLayerID,
        localLayerIDs: [MetalSharedLayerID]
    ) throws {
        let offscreenStack = try MetalStack.sharedSelectorStack()
        
        self.prefferedFPS = offscreenStack.prefferedFPS
        super.init()
        let encoderFactory = try M26SelectorRenderEncoderFactory(
            stack: offscreenStack,
            backgroundLayerID: backgroundLayerID,
            localLayerIDs: localLayerIDs,
            viewContext: { [weak self] in
                guard let self else {
                    return M26SelectorViewContext(
                        color: .black,
                        selectorSize: .zero,
                        parentOffset: .zero
                    )
                }
                guard let backgroundView = MetalSharedTextures.view(onLayer: backgroundLayerID) else {
                    return M26SelectorViewContext(
                        color:  _color,
                        selectorSize: _selectorSize,
                        parentOffset: .zero
                    )
                }
                return M26SelectorViewContext(
                    color: _color,
                    selectorSize: _selectorSize,
                    parentOffset: view.convert(selectorCanvasLayer.bounds.origin, to: backgroundView),
                )
            }
        )
        let redrawSignal = DefaultMetalSignal<TimeInterval>()
        selectorCanvasLayer = try MetalLayer(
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
        view.layer.addSublayer(selectorCanvasLayer)
        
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
    
    public func updateParent(
        size: CGSize
    ) {
        guard size != validSize else {
            if size.equalTo(.zero) {
                validSize = nil
            }
            return
        }
        validSize = size
        view.frame = CGRect(origin: .zero, size: size)
        selectorCanvasLayer.frame = view.bounds

        if let displayLinkSub, displayLinkSub.isPaused {
            displayLinkSub.isPaused = false
        }
    }

    public func updateSelector(
        frame: CGRect,
        velocityX: CGFloat,
        isLifted: Bool
    ) {
        let isInit = _selectorSize.equalTo(.zero)
        _selectorSize = frame.size
        _isLifted = isLifted
        updateOffsetX(offsetX: Float(frame.origin.x), velocityX: Float(velocityX), interactive: isLifted, animated: !isInit)
    }

    public func updateLiftedPosition(
        center: CGPoint,
        velocityX: CGFloat
    ) {
        let offsetX = Float(center.x - _selectorSize.width / 2)
        updateOffsetX(offsetX: offsetX, velocityX: Float(velocityX), interactive: true)
    }
    
    private func updateOffsetX(offsetX: Float, velocityX: Float = 0.0, interactive: Bool, animated: Bool = true) {
        if interactive {
            animator.interactive(offsetX: offsetX, velocityX: velocityX)
        } else {
            animator.stopInteractive()
            animator.append(.moveX(offset: offsetX, scale: 1.0, duration: animated ? 0.25 : 0.0), interrupt: true)
        }
    }

    public func updateColor(
        isDark: Bool
    ) {
        _color = (isDark ? UIColor.black : UIColor.white).withAlphaComponent(0.1)
    }
}

extension MetalStack {
    private static var sharedForSelector: MetalStack?

    fileprivate static func sharedSelectorStack() throws -> MetalStack {
        if let sharedForSelector {
            return sharedForSelector
        }
        let stack = try MetalStack(
            prefferedSampleCount: 8
        )
        sharedForSelector = stack
        return stack
    }
}

