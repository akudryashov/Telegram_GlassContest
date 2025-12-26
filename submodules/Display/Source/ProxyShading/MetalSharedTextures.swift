//
//  Created by qubasta on 24.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//   

import Foundation
import UIKit
import MetalView

@frozen
public enum MetalSharedLayerID: String {
    case tabbarController
    case tabbar
    case tabbarButtons
    case chat
}

public enum MetalSharedTextures {
    public static let repository: MetalSharedTexturesRepository = MetalSharedTexturesRepositoryImpl()

    public static func provider(onLayer: MetalSharedLayerID) -> (any TextureProvider)? {
        repository.provider(onLayer: onLayer)
    }

    public static func view(onLayer: MetalSharedLayerID) -> UIView? {
        repository.view(onLayer: onLayer)
    }
}

public protocol MetalSharedTexturesRepository {
    func provider(onLayer: MetalSharedLayerID) -> TextureProvider?
    func view(onLayer: MetalSharedLayerID) -> UIView?

    func registerProvider(
        provider: TextureProvider,
        view: UIView,
        onLayer: MetalSharedLayerID
    ) throws
}

private final class MetalSharedTexturesRepositoryImpl: MetalSharedTexturesRepository {
    enum Errors: Error {
        case providerExisted
    }
    private struct Context {
        weak var view: UIView?
        let provider: TextureProvider
    }

    private var contexts: [MetalSharedLayerID: Context] = [:]

    func provider(onLayer: MetalSharedLayerID) -> (any TextureProvider)? {
        assert(Thread.isMainThread)
        updateContextIfNeeded(onLayer)
        return contexts[onLayer]?.provider
    }

    func view(onLayer: MetalSharedLayerID) -> UIView? {
        assert(Thread.isMainThread)
        updateContextIfNeeded(onLayer)
        return contexts[onLayer]?.view
    }

    func registerProvider(
        provider: any TextureProvider,
        view: UIView,
        onLayer: MetalSharedLayerID
    ) throws {
        assert(Thread.isMainThread)
        updateContextIfNeeded(onLayer)
        guard contexts[onLayer].isNone else {
            throw Errors.providerExisted
        }
        contexts[onLayer] = Context(view: view, provider: provider)
    }

    private func updateContextIfNeeded(_ layer: MetalSharedLayerID) {
        let context = contexts[layer]
        if let context, context.view.isNone {
            contexts[layer] = nil
        }
    }
}
