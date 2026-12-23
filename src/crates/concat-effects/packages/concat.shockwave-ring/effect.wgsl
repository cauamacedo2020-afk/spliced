// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Jareer Abdullah and Concat contributors
// SPDX-FileCopyrightText: 2026 Spliced contributors


// Smooth value noise in 0..1.
fn vnoise(p: vec2<f32>, seed: f32) -> f32 {
    let i = floor(p);
    let f = p - i;
    let u = f * f * (vec2<f32>(3.0) - 2.0 * f);
    let a = hash(i, seed);
    let b = hash(i + vec2<f32>(1.0, 0.0), seed);
    let c = hash(i + vec2<f32>(0.0, 1.0), seed);
    let d = hash(i + vec2<f32>(1.0, 1.0), seed);
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Layered noise, 0..1.
fn fbm(p: vec2<f32>, seed: f32) -> f32 {
    var sum = 0.0;
    var amp = 0.5;
    var q = p;
    for (var o = 0; o < 4; o++) {
        sum += amp * vnoise(q, seed + f32(o) * 13.0);
        q = q * 2.03 + vec2<f32>(1.7, 9.2);
        amp *= 0.5;
    }
    return sum / 0.9375;
}

// Frame coordinates in heights, so shapes are round on any aspect.
fn frame_p(uv: vec2<f32>) -> vec2<f32> {
    return (uv - vec2<f32>(0.5)) * vec2<f32>(frame.size.x / frame.size.y, 1.0);
}

fn pct(v: f32) -> f32 {
    return clamp(v, 0.0, 100.0) / 100.0;
}

struct Params { amount: f32, radius: f32, width: f32 }

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let a = pct(params.amount);
    let aspect = frame.size.x / frame.size.y;
    let p = frame_p(uv);
    let d = length(p);
    // the ring travels outward and repeats; radius sets where it starts
    let travel = fract(frame.time * 0.6 + pct(params.radius) * 0.5);
    let ring = travel * 0.95;
    let w = mix(0.02, 0.18, pct(params.width));
    let x = (d - ring) / w;
    let bump = exp(-x * x);
    let dir = p / max(d, 1e-4);
    let shift = dir * bump * x * 0.06 * a;
    let suv = uv - vec2<f32>(shift.x / aspect, shift.y);
    let c = sample(suv);
    let rim = bump * 0.35 * a * (1.0 - smoothstep(0.8, 1.0, travel));
    return vec4<f32>(c.rgb + vec3<f32>(rim) * c.a, c.a);
}
