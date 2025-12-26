//
//  Created by qubasta on 20.12.2025.
//  Copyright © 2025 qubasta. All rights reserved.
//  

#ifndef constants_h
#define constants_h

constant float kAntiAliasing = 0.04; // should be > 0
// Blur
constant float kBlurRadius = 6.f;
constant float kBlurStepSize = 1.0 / 512.f;

// Edge and lens
constant float kBorderSize = 0.1;
constant float kRefractiveIndexBackground = 3.0;
constant float kRefractiveIndexLens = 1.03;
constant float kChromaticAberration = 0.02;    // 0.0 = no color fringing, >0 = more fringing
constant float kLightForce = 1.5;

#endif /* constants_h */
