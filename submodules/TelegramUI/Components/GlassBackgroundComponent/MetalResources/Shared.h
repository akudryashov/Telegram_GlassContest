//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#ifndef Shared_h
#define Shared_h

#include "Constants.h"

half4
anti_aliasing(float sdf,
              half4 color,
              half4 background,
              float step = kAntiAliasing);

float2
applyTransform(metal::float3x3 transform, float2 xy);

struct Vertex
{
    float4 position [[position]];
};
struct VertexPass
{
    float4 position [[position]];
    float2 uv;
};

struct BaseContext
{
    float2 size;
    float2 deltaSize;
    metal::float3x3 transform;
};

struct Uniforms
{
    metal::float4x4 modelViewProjectionMatrix;
};

#endif /* Shared_h */
