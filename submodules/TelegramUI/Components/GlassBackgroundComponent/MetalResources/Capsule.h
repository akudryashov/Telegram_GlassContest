//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#ifndef capsule_h
#define capsule_h

#include <metal_stdlib>
using namespace metal;

struct Capsule {
    float2 size;
    float2 center;
    float cornerRadius;

    Capsule(float2 center,
            float2 size,
            float cornerRadius) {
        this->size = size;
        this->center = center;
        this->cornerRadius = min(cornerRadius, min(size.x, size.y) / 2);
    }

    float sdf(float2 xy) {
        auto halfSize = size / 2;
        auto rel = xy - center;

        auto value = abs(rel);
        if(value.y > halfSize.y || value.x > halfSize.x) {
            return 0;
        }

        auto distFromCorner = (halfSize - value) / cornerRadius;
        if (distFromCorner.x <= 1.0 && distFromCorner.y <= 1.0) {
            return 1.0 - distance(distFromCorner - 1.0, 0.0);
        } else {
            if (distFromCorner.x > 1.0 && distFromCorner.y > 1.0) {
                return 1.0;
            }
            if (distFromCorner.x < distFromCorner.y) {
                return abs(distFromCorner.x);
            } else {
                return abs(distFromCorner.y);
            }
        }
    }

    float2 normals(float2 xy) {
        auto halfSize = size / 2;
        auto rel = xy - center;

        auto signs = sign(rel);
        auto value = abs(rel);

        auto normal = float2(0);
        auto distFromCorner = (halfSize - value) / cornerRadius;
        if (distFromCorner.x <= 1 && distFromCorner.y <= 1) {
            normal = signs * (1 - distFromCorner);
        } else {
            if (distFromCorner.x < distFromCorner.y) {
                normal = signs * float2(1, 0);
            } else {
                normal = signs * float2(0, 1);
            }
        }

        return -normalize(normal);
    }
};


#endif /* capsule_h */
