//
//  Created by qubasta on 08.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Foundation

extension CGSize {
    public func scaled(_ scale: CGFloat) -> Self {
        CGSize(width: width * scale, height: height * scale)
    }
}

extension CGFloat {
    public func clamp(min m: Self, max M: Self) -> Self {
        if self < m { m }
        else if self > M { M }
        else { self }
    }
}

extension CGPoint {
    public static func distance(from p1: CGPoint, to p2: CGPoint) -> CGFloat {
        let xDist = p2.x - p1.x
        let yDist = p2.y - p1.y
        return sqrt((xDist * xDist) + (yDist * yDist))
    }

    public func scaled(_ scale: CGFloat) -> Self {
        CGPoint(x: x * scale, y: y * scale)
    }
}

extension Array {
    @inlinable
    public func nonull<T>() -> [T] where Element == T? {
        compactMap { $0 }
    }
}

extension Optional {
    @inlinable
    public func get(elseThrow error: @autoclosure () -> Error) throws -> Wrapped {
        guard let value = self else {
            throw error()
        }
        return value
    }

    @inlinable
    public var isSome: Bool { self != nil }

    @inlinable
    public var isNone: Bool { !isSome }
}
