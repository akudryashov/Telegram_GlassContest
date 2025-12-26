//
//  Created by qubasta on 06.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

public final class MetalLogger {
    private let debugging = true

    public func debug(_ message: @autoclosure () -> String) {
        if debugging {
            print(message())
        }
    }

    public func error(_ message: @autoclosure () -> String) {
        print("ERROR 🛑: \(message())")
    }

    public func warn(_ message: @autoclosure () -> String) {
        print("WARNING ⚠️: \(message())")
    }

    public static var shared: MetalLogger = .init()
}
