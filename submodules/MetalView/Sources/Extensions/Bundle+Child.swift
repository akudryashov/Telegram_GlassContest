//
//  Created by qubasta on 23.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Foundation

private struct FailureToFindBundle: Error {}
private struct FailureToCreateBundle: Error {}
extension Bundle {
    public func childBundle(named: String) throws -> Bundle {
        let path = try path(forResource: named, ofType: "bundle")
            .get(elseThrow: FailureToFindBundle())
        return try Bundle(path: path)
            .get(elseThrow: FailureToCreateBundle())
    }
}
