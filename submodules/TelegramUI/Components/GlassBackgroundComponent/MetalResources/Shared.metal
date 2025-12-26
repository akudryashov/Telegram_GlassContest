//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#include <metal_stdlib>
#include "Shared.h"
#include "Texture.h"
using namespace metal;

half4
anti_aliasing(float sdf,
              half4 color,
              half4 background,
              float step)
{
    auto pt = smoothstep(step, 0.0, sdf);
    if (pt > step) {
        return half4(0);
    }
    return mix(color, background, pt);
}

float2
applyTransform(float3x3 transform, float2 xy) {
    return (transform * float3(xy, 1)).xy;
}

vertex Vertex
vertex_main(const device Vertex *vertices [[buffer(0)]],
            constant Uniforms *uniforms [[buffer(1)]],
            uint vid                    [[vertex_id]])
{
    Vertex outVert;
    outVert.position = uniforms->modelViewProjectionMatrix * vertices[vid].position;

    return outVert;
}

constant float2 quadVertices[] = {
    float2(-1, -1),
    float2(-1,  1),
    float2( 1,  1),
    float2(-1, -1),
    float2( 1,  1),
    float2( 1, -1)
};

vertex VertexPass
vertex_pass(unsigned short vid [[vertex_id]])
{
    const float2 position = quadVertices[vid];

    VertexPass out;

    out.position = float4(position, 0, 1);
    out.position.y *= -1;
    out.uv = position * 0.5f + 0.5f;

    return out;
}

fragment half4
fragment_pass_texture(VertexPass vert                [[stage_in]],
                      texture2d<half, access::sample> texture0 [[texture(0)]])
{
    constexpr sampler texSampler(min_filter::nearest, mag_filter::nearest, mip_filter::none);

    auto texture = Texture {
        .texture = texture0,
        .texSampler = texSampler
    };

    return texture.tile(vert.uv);
}
