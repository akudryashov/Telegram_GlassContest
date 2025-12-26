//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#ifndef Texture_h
#define Texture_h

#include "Constants.h"
using namespace metal;

struct Texture {
    texture2d<half, access::sample> texture;
    sampler texSampler;
    float2 offset = float2(0, 0);
    float2 multiplier = float2(1, 1);
    float2 divider = float2(1, 1);
    bool inversedY = false;

    half4 tile(float2 uv) const {
        if(inversedY) {
            uv.y = 1 - uv.y;
        }
        return texture.sample(texSampler, (uv * multiplier + offset) / divider);
    }

    half3 blurred(float2 uv) const {
        half3 sum = 0;

        for (int i = -int(kBlurRadius); i <= int(kBlurRadius); i++) {
            float2 offset = float2(float(i) * kBlurStepSize, 0.0);
            sum += tile(uv + offset).rgb;
        }

        float weight = 1.0 / (2.0 * kBlurRadius + 1.0);
        return sum * weight;
    }
};

struct CompositeTexture {
    const Texture background;
    const Texture layer;

    half4 tile(float2 uv) const {
        auto layerColor = layer.tile(uv);
        auto pt = clamp(length(layerColor.rgb) * 1000.0, 0.0, 1.0);
        return mix(background.tile(uv), layerColor, pt);
    }
};

#endif /* Texture_h */
