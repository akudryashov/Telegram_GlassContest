//
//  Created by qubasta on 26.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

import MetalView

struct M26TextureStorage: TextureProvider {
    private let textures: [TextureBox]
    private let heap: TextureHeap
    private let texturesCount: Int

    init(
        label: String,
        stack: MetalStack
    ) throws {
        texturesCount = stack.framesCount
        heap = TextureHeap(
            device: stack.device,
            textureCount: texturesCount,
            pixelFormat: stack.pixelFormat
        )
        textures = (0..<texturesCount).map {
            let fence = stack.device.makeFence()
            fence?.label = "\(label)_\($0)"
            return TextureBox(fence: fence)
        }
    }

    func textureBox(atIndex: Int) -> TextureBox {
        textures[atIndex]
    }

    func updateTexturesIfNeeded(width: Int, height: Int) {
        let texture = textures[0].value
        guard texture.isNone || texture?.width != width, texture?.height != height else { return }
        for i in 0..<texturesCount {
            textures[i].value = try? heap.makeTexure(width: width, height: height)
        }
    }
}
