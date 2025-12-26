//
//  Created by qubasta on 06.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Foundation

@propertyWrapper
final class ResettableLazy<Item> {
    private let intiializer: () -> Item
    private var value: Item?

    var wrappedValue: Item {
        guard Thread.isMainThread else {
            fatalError("should be on main")
        }
        
        if let value {
            return value
        } else {
            let value = intiializer()
            self.value = value
            return value
        }
    }

    init(_ initializer: @escaping () -> Item) {
        self.intiializer = initializer
    }
    
    func reset() {
        value = nil
    }
}
