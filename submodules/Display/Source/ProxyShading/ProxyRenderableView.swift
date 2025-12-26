//
//  Created by qubasta on 24.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//

import UIKit
import MetalView
import MetalKit

private enum ProxyViewKind {
    case caRender(shouldDisplay: Bool)
    case cgContext
}

private struct ProxyRenderableDisabled: Error {}
private func kUseProxing(_ id: MetalSharedLayerID) throws -> ProxyViewKind {
    switch id {
    case .tabbarController:
        .caRender(shouldDisplay: true)
    case .chat:
        .cgContext
    case .tabbarButtons:
        .caRender(shouldDisplay: false)
    case .tabbar:
        throw ProxyRenderableDisabled()
    }
}

public enum ProxyRenderable {
    public static func makeView(sharedLayerID: MetalSharedLayerID) -> UIView {
        do {
            let type = try kUseProxing(sharedLayerID)
            switch type {
            case let .caRender(shouldDisplay):
                return try CARendererProxyRenderableView(sharedLayerID: sharedLayerID, shouldDisplay: shouldDisplay)
            case .cgContext:
                return try CGContextProxyRenderableView(sharedLayerID: sharedLayerID)
            }
        } catch {
            return UIView(frame: CGRect())
        }
    }
}

private final class CGContextProxyRenderableView: UIView {
    private let storage: CGContextProxyStorage
    private let loader: MTKTextureLoader
    private var lastSize: CGSize = .zero

    private var index = 0
    private let framesCount: Int

    private var sub: SharedDisplayLinkDriverLink?

    public init(sharedLayerID: MetalSharedLayerID) throws {
        let metalStack = try MetalStack(
            clearColor: MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1),
        )
        framesCount = metalStack.framesCount
        storage = CGContextProxyStorage(textures: Array(repeating: TextureBox(), count: framesCount))
        loader = MTKTextureLoader(device: metalStack.device)
        super.init(frame: CGRect())
        try MetalSharedTextures.repository.registerProvider(
            provider: storage,
            view: self,
            onLayer: sharedLayerID
        )

        sub = SharedDisplayLinkDriver.shared.add(framesPerSecond: .fps(metalStack.prefferedFPS)) { [unowned self] _ in
            render()
        }
    }

    private func render() {
        guard superview.isSome, window.isSome else { return }
        do {
            storage.textures[index].value = try drawTexture(loader: loader)
            index = (index + 1) % framesCount
        } catch {
            MetalLogger.shared.error("failed to load texture: \(error)")
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private struct CGContextProxyStorage: TextureProvider {
    let textures: [TextureBox]

    func textureBox(atIndex: Int) -> TextureBox {
        textures[atIndex]
    }
}

extension UIView {
    fileprivate func renderTexture(
        heap: TextureHeap
    ) -> MTLTexture? {
        guard let context = CGContext.make(size: bounds.size) else { return nil }
        let width = Int(context.width)
        let height = Int(context.height)
        guard let data = context.data, let texture = try? heap.makeTexure(width: width, height: height) else { return nil }
        layer.render(in: context)

        texture.replace(
            region: MTLRegionMake2D(0, 0, context.width, context.height),
            mipmapLevel: 0,
            withBytes: data,
            bytesPerRow: context.bytesPerRow
        )
        return texture
    }

    private struct NilCGImage: Error {}
    fileprivate func drawTexture(
        loader: MTKTextureLoader
    ) throws -> MTLTexture? {
        UIGraphicsBeginImageContextWithOptions(bounds.size, false, 1.0)
        let completed = drawHierarchy(in: bounds, afterScreenUpdates: false)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        guard completed, let cgImage = image?.cgImage else { throw NilCGImage() }
        let options: [MTKTextureLoader.Option: Any] = [
            .SRGB: NSNumber(value: false),
            .textureUsage: NSNumber(value: MTLTextureUsage.shaderRead.rawValue),
            .textureStorageMode: NSNumber(value: MTLStorageMode.shared.rawValue),
            .origin: MTKTextureLoader.Origin.topLeft,
        ]
        return try loader.newTexture(cgImage: cgImage, options: options)
    }
}


private struct CARendererProxyLayerError: Error {}
private final class CARendererProxyRenderableView: UIView {
    private let id: MetalSharedLayerID
    private let contentsView = UIView()
    private let displayView: CARendererDisplayView?
    private let renderer: LayerCARenderer

    private var sub: SharedDisplayLinkDriverLink?

    public var onLayout: (() -> Void)?

    override class var layerClass: AnyClass {
        CARendererProxyLayer.self
    }
    
    public init(sharedLayerID: MetalSharedLayerID, shouldDisplay: Bool) throws {
        let metalStack = try MetalStack(
            clearColor: MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1),
            prefferedSampleCount: 8,
        )
        let renderer = try LayerCARenderer(stack: metalStack)
        displayView = shouldDisplay ? CARendererDisplayView(renderer: renderer) : nil
        self.renderer = renderer
        try MetalSharedTextures.repository.registerProvider(
            provider: renderer,
            view: contentsView,
            onLayer: sharedLayerID
        )
        self.id = sharedLayerID

        super.init(frame: .zero)
        let proxyLayer = try (self.layer as? CARendererProxyLayer).get(elseThrow: CARendererProxyLayerError())

        if let displayView {
            super.addSubview(displayView)
        }
        contentsView.transform = CGAffineTransform(scaleX: 1.0, y: -1.0)
        contentsView.layer.isGeometryFlipped = true
        contentsView.layer.shouldRasterize = true
        contentsView.layer.rasterizationScale = 2.0
        super.addSubview(contentsView)

        sub = SharedDisplayLinkDriver.shared.add(framesPerSecond: .max) { [unowned self] _ in
            render()
        }
        proxyLayer.contentsLayer = contentsView.layer
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func render() {
        guard superview.isSome && window.isSome, contentsView.layer.bounds.width > 0, contentsView.layer.bounds.height > 0 else {
            MetalLogger.shared.debug("[ProxyRenderableView](\(id)) skips render")
            return
        }
        contentsView.layer.isGeometryFlipped = true
        _ = try? renderer.render(layer: contentsView.layer)
        displayView?.redraw()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        contentsView.frame = bounds
        displayView?.frame = bounds
        self.onLayout?()
    }

    override func addSubview(_ view: UIView) {
        contentsView.addSubview(view)
    }
    override func insertSubview(_ view: UIView, at index: Int) {
        contentsView.insertSubview(view, at: index)
    }
    override func insertSubview(_ view: UIView, aboveSubview siblingSubview: UIView) {
        contentsView.insertSubview(view, aboveSubview: siblingSubview)
    }
    override func insertSubview(_ view: UIView, belowSubview siblingSubview: UIView) {
        contentsView.insertSubview(view, belowSubview: siblingSubview)
    }
    override func bringSubviewToFront(_ view: UIView) {
        contentsView.bringSubviewToFront(view)
    }
    override func sendSubviewToBack(_ view: UIView) {
        contentsView.sendSubviewToBack(view)
    }
}

private final class CARendererDisplayView: UIView {
    let renderer: LayerCARenderer

    init(renderer: LayerCARenderer) {
        self.renderer = renderer
        
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func redraw() {
        layer.contents = renderer.lastSurface().ioSurface
    }
}

private final class CARendererProxyLayer: CALayer {
    var contentsLayer: CALayer?

    override func addSublayer(_ layer: CALayer) {
        if let contentsLayer {
            contentsLayer.addSublayer(layer)
        } else {
            super.addSublayer(layer)
        }
    }
    override func insertSublayer(_ layer: CALayer, at idx: UInt32) {
        if let contentsLayer {
            contentsLayer.insertSublayer(layer, at: idx)
        } else {
            super.insertSublayer(layer, at: idx)
        }
    }
    override func insertSublayer(_ layer: CALayer, above sibling: CALayer?) {
        if let contentsLayer {
            contentsLayer.insertSublayer(layer, above: sibling)
        } else {
            super.insertSublayer(layer, above: sibling)
        }
    }
    override func insertSublayer(_ layer: CALayer, below sibling: CALayer?) {
        if let contentsLayer {
            contentsLayer.insertSublayer(layer, below: sibling)
        } else {
            super.insertSublayer(layer, below: sibling)
        }
    }
    override func replaceSublayer(_ oldLayer: CALayer, with newLayer: CALayer) {
        if let contentsLayer {
            contentsLayer.replaceSublayer(oldLayer, with: newLayer)
        } else {
            super.replaceSublayer(oldLayer, with: newLayer)
        }
    }
}

