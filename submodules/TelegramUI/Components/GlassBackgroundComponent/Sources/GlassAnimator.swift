//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//

import simd
import Foundation
import MetalView
import QuartzCore

final class GlassAnimator {
    enum Function {
        case moveX(offset: Float, scale: Float?, duration: Float? = nil)
        case scale(Float, duration: Float? = nil)
        case identity(duration: Float? = nil)

        static let identity: Self = .identity(duration: nil)
    }

    private var queue = QueueContainer<Function>()
    private var currentFunction: MetalFunction?
    private var interactiveFunction = InteractiveFunction()
    private var onInteractive = false

    func append(_ function: Function, interrupt: Bool) {
        guard !onInteractive else { return }

        if interrupt {
            queue.flush()
            currentFunction = nil
        }
        queue.enqueue(function)
    }

    func modify(time: Float, context: inout MetalBaseContext) {
        guard !onInteractive else {
            _ = interactiveFunction.modify(time: time, context: &context)
            return
        }

        checkNext(time: time, context: context)
        guard let currentFunction else { return }

        if currentFunction.modify(time: time, context: &context) {
            self.currentFunction = nil
        }
    }

    private func checkNext(time: Float, context: MetalBaseContext) {
        guard currentFunction.isNone else { return }

        switch queue.dequeue() {
        case let .moveX(value, scale, duration):
            let scale = scale ?? .baseScale
            let next = matrix_float3x3_affine(xScale: scale, yScale: scale, xTranslate: value)
            currentFunction = AffineFunction(
                start: time,
                from: context.transform,
                to: next,
                duration: duration
            )
        case let .scale(value, duration):
            currentFunction = AffineFunction(
                start: time,
                from: context.transform,
                to: matrix_float3x3_affine(xScale: value, yScale: value),
                duration: duration
            )
        case let .identity(duration):
            currentFunction = AffineFunction(
                start: time,
                from: context.transform,
                to: matrix_float3x3_affine(xScale: 1, yScale: 1, xTranslate: context.transform[0][2]),
                duration: duration
            )
        default:
            currentFunction = nil
        }
    }

    func interactive(offsetX: Float, velocityX: Float) {
        onInteractive = true
        interactiveFunction.offsetX = offsetX
        interactiveFunction.velocityX = Float(
            (velocityX * .velocityScale)
                .clamp(min: .minVelocity, max: .maxVelocity)
        )
    }

    func stopInteractive() {
        onInteractive = false
    }
}

extension Float {
    fileprivate static let velocityScale: Self = 0.0002
    fileprivate static let maxVelocity: Self = 0.3
    fileprivate static let minVelocity: Self = -0.3
    fileprivate static let baseScale: Self = 1.4

    fileprivate func clamp(min m: Self, max M: Self) -> Self {
        if self < m { m }
        else if self > M { M }
        else { self }
    }
}

private final class InteractiveFunction: MetalFunction {
    var offsetX: Float = 0.0
    var velocityX: Float = 0.0

    func modify(time: simd_float1, context: inout MetalBaseContext) -> Bool {
        let liquidScaleX: Float = 1.0 + velocityX
        let liquidScaleY = 1.0 / liquidScaleX

        let duration = Float(TimeInterval.frames(1))
        let function = AffineFunction(
            start: time - duration,
            from: context.transform,
            to: matrix_float3x3_affine(
                xScale: .baseScale * liquidScaleX,
                yScale: .baseScale * liquidScaleY,
                xTranslate: offsetX
            ),
            speed: 3.6
        )
        _ = function.modify(time: time, context: &context)

        return false
    }
}

private struct QueueContainer<T> {
    private var elements: [T] = []

    var isEmpty: Bool {
        elements.isEmpty
    }

    mutating func enqueue(_ value: T) {
      elements.append(value)
    }

    mutating func dequeue() -> T? {
      guard !elements.isEmpty else {
        return nil
      }
      return elements.removeFirst()
    }

    mutating func flush() {
        elements = []
    }

    var head: T? {
      return elements.first
    }

    var tail: T? {
      return elements.last
    }
}
