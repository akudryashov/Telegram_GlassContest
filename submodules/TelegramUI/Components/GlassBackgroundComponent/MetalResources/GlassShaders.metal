//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#include <metal_stdlib>
#include "Capsule.h"
#include "Constants.h"
#include "Shared.h"
#include "Texture.h"
using namespace metal;

float smooth(float x, float level) {
    return clamp(x, 0.0, level) / level;
}

half4
shader_glass_blurred(float2 uv,
                     float2 size,
                     float sdf,
                     float2 normal,
                     const Texture texture,
                     half4 color)
{
    auto solid = clamp(sdf * 10000.0, 0.0, 1.0);
    auto grad = smoothstep(0.0, 1.5, abs(uv.x - uv.y));
    auto border = grad * (solid - smooth(sdf, kBorderSize));

    auto normalizedDist = 1.0 - sdf;
    auto toCenter = normalizedDist * normal;
    auto distortion = pow(normalizedDist, 8.0);
    distortion = clamp(distortion * 0.1, 0.0, 1.0);
    auto distorted = toCenter * distortion * kRefractiveIndexBackground;

    half3 fragColor = texture.blurred(uv + distorted).rgb;
    fragColor = mix(fragColor, color.rgb, color.a);
    fragColor = half3(clamp(fragColor + half3(border), 0.0, 1.0));
    return half4(fragColor, 1.0);
}

struct M26BackgroundContext
{
    float2 size;
    float2 deltaSize;
    metal::float3x3 transform;
    float2 touch;
    float4 color;
    float cornerRadius;
};

fragment half4
fragment_background(Vertex vert                                  [[stage_in]],
                    constant M26BackgroundContext* context       [[buffer(0)]],
                    texture2d<half, access::sample> textureLayer [[texture(0)]])
{
    constexpr sampler texSampler(min_filter::nearest, mag_filter::nearest, mip_filter::none);
    auto size = context->size - 2 * context->deltaSize;
    size = applyTransform(context->transform, size);

    auto xy = vert.position.xy - (context->size - size) / 2;
    auto uv = vert.position.xy / context->size;

    if(xy.x < 0 || xy.y < 0 || xy.x > size.x || xy.y > size.y) {
        discard_fragment();
    }

    auto capsule = Capsule(size / 2, size, context->cornerRadius);
    auto sdf = capsule.sdf(xy);
    auto normal = capsule.normals(xy);

    auto texture = Texture {
        .texture = textureLayer,
        .texSampler = texSampler
    };

    auto glass = shader_glass_blurred(uv, size, sdf, normal, texture, half4(context->color));
    auto scalePt = clamp(length(size / context->size) - 1.0, 0.0, 1.0);

    auto touch = context->touch;
    if (touch.x >= 0.0 && touch.y >= 0.0) {
        auto touchDist = abs((xy.x - touch.x) / context->size.x);
        auto light = kLightForce * smoothstep(0.5, 0.0, touchDist);
        glass = mix(glass, half4(1.0), clamp(light * scalePt, 0.0, 1.0));
    }

    return anti_aliasing(sdf, glass, texture.tile(uv));
}

struct M26SelectorContext
{
    float2 size;
    float2 parentSize;
    float2 deltaSize;
    metal::float3x3 transform;
    float4 color;
};

half4
shader_glass_clear(float2 uv,
                   float2 size,
                   float sdf,
                   float2 normal,
                   const CompositeTexture texture,
                   half4 color)
{
    auto solid = clamp(sdf * 10000.0, 0.0, 1.0);
    auto grad = smoothstep(0.0, 1.5, abs(uv.x + uv.y - 1.0));
    auto border = grad * (solid - smooth(sdf, kBorderSize));

    auto normalizedDist = 1.0 - sdf;
    auto toCenter = normalizedDist * normal;
    auto distortion = pow(normalizedDist, 8.0);
    distortion = clamp(distortion * 0.1, 0.0, 1.0);
    auto distorted = toCenter * distortion * kRefractiveIndexLens;

    auto caOffset = kChromaticAberration * toCenter * (solid - smooth(sdf, 0.45));

    auto fragColor = half3(0);
    if (length(caOffset) > 0) {
        fragColor.r = texture.tile(uv + distorted + caOffset).r;
        fragColor.g = texture.tile(uv + distorted).g;
        fragColor.b = texture.tile(uv + distorted - caOffset).b;
    } else {
        fragColor = texture.tile(uv + distorted).rgb;
    }

    fragColor = mix(fragColor, color.rgb, color.a);
    fragColor = half3(clamp(fragColor + half3(border), 0.0, 1.0));
    return half4(fragColor, 1.0);
}

half4
distortedButtons(float2 uv,
                 float2 size,
                 float sdf,
                 float2 normal,
                 const Texture texture)
{
    auto normalizedDist = 1.0 - sdf;
    auto toCenter = normalizedDist * normal;
    auto distortion = pow(normalizedDist, 8.0);
    distortion = clamp(distortion * 0.1, 0.0, 1.0);
    auto distorted = toCenter * distortion * kRefractiveIndexLens;

    auto fragColor = half4(0);
    fragColor.rgb = texture.tile(uv + distorted).rgb;
    fragColor.a = smoothstep(0.0h, 1.0h, fragColor.r);

    return fragColor;
}

half grayscale(half4 input)
{
  return input.r * 0.21 + input.g * 0.72 + input.b * 0.07;
}

fragment half4
fragment_selector(Vertex vert                                    [[stage_in]],
                  constant M26SelectorContext* context           [[buffer(0)]],
                  texture2d<half, access::sample> textureScreen  [[texture(0)]],
                  texture2d<half, access::sample> textureParent  [[texture(1)]],
                  texture2d<half, access::sample> textureButtons [[texture(2)]])
{
    constexpr sampler texSampler(min_filter::nearest, mag_filter::nearest, mip_filter::none);
    auto size = context->size;
    size = applyTransform(context->transform, size);
    auto xy = vert.position.xy - float2((context->size - size).x / 2 + context->transform[0].z + context->deltaSize.x, (context->parentSize - size).y / 2);

    if(/* xy.x < 0 || xy.x > size.x || */ xy.y > size.y || xy.y < 0) {
        discard_fragment();
    }
    auto capsule = Capsule(size / 2, size, size.x);
    auto sdf = capsule.sdf(xy);
    auto normal = capsule.normals(xy);

    auto textureBg = Texture {
        .texture = textureScreen,
        .texSampler = texSampler
    };
    auto textureBar = Texture {
        .texture = textureParent,
        .texSampler = texSampler
    };
    auto textureBtns = Texture {
        .texture = textureButtons,
        .texSampler = texSampler
    };

    auto composite = CompositeTexture {
        .background = textureBg,
        .layer = textureBar
    };

    auto scalePt = smoothstep(0.0, 1.0, length(size / context->size) - 1);
    auto uv = vert.position.xy / context->parentSize;

    auto glass = shader_glass_clear(uv, size, sdf, normal, composite, half4(context->color));
    auto color = mix(half4(0.7), glass, scalePt);

    auto bUV = (vert.position.xy - context->deltaSize) / (context->parentSize - context->deltaSize * 2);
    auto outButtonsSdf = smoothstep(0.0, 1.0, float(textureBtns.tile(bUV).r));
    auto outButtonsColor = half4(textureBtns.tile(bUV).rgb, outButtonsSdf);

    if(xy.x < 0 || xy.x > size.x || xy.y > size.y || xy.y < 0) {
        return outButtonsColor;
    }
    auto buttonsColorInGlass = distortedButtons(bUV, size, sdf, normal, textureBtns);
    auto buttonsSdf = smoothstep(0.0, 1.0, float(textureBtns.tile(bUV).r));
    auto buttonsColor = half4(textureBtns.tile(bUV).rgb, buttonsSdf);
    buttonsColor = mix(buttonsColor, buttonsColorInGlass, scalePt);

    auto isWhite = smoothstep(0.7h, 0.75h, grayscale(buttonsColor));
    buttonsColor = mix(buttonsColor, half4(0, 0.47, 1.0, buttonsColor.a), isWhite); // Blue tint here
    color = mix(color, buttonsColor, buttonsColor.a);

    auto backgroundColor = mix(composite.tile(uv), outButtonsColor, outButtonsColor.a);

    return anti_aliasing(sdf, color, backgroundColor);
}
