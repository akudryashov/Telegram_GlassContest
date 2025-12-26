//
//  Created by qubasta on 06.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import Combine

public typealias DefaultMetalSignal<Output> = PassthroughSubject<Output, Never>
public typealias MetalSignal<Output> = AnyPublisher<Output, Never>
