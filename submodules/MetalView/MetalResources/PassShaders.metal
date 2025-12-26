//
//  Created by qubasta on 23.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#include <metal_stdlib>
using namespace metal;

struct VertexPass
{
    float4 position [[position]];
    float2 uv;
};

/// The normalized device coordinates (NDC) for two triangles that form a full-screen quad.
constant float2 quadVertices[] = {
    float2(-1, -1),
    float2(-1,  1),
    float2( 1,  1),
    float2(-1, -1),
    float2( 1,  1),
    float2( 1, -1)
};

vertex VertexPass
pass_vertex_pass(unsigned short vid [[vertex_id]])
{
    const float2 position = quadVertices[vid];

    VertexPass out;

    out.position = float4(position, 0, 1);
    out.position.y *= -1;
    out.uv = position * 0.5f + 0.5f;

    return out;
}

fragment half4
pass_fragment_pass(VertexPass vert                [[stage_in]],
                      texture2d<half, access::sample> texture0 [[texture(0)]])
{
    constexpr sampler texSampler(min_filter::nearest, mag_filter::nearest, mip_filter::none);

    return texture0.sample(texSampler, vert.uv);
}

