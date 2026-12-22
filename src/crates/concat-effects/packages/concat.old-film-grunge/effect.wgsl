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

struct Params { amount: f32, scratches: f32, flicker: f32 }

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let a = pct(params.amount);
    let f = floor(frame.time * 24.0);
    // monochrome, slightly faded
    var g = luma(c.rgb);
    g = mix(g, g * 0.86 + 0.025, a);
    // lamp flicker
    let fl = (hash(vec2<f32>(f, 7.0), 11.0) - 0.5) * pct(params.flicker) * 0.35;
    g = g * (1.0 + fl * a);
    // heavy grain, coarser than fine stock
    let px = floor(uv * frame.size * 0.5);
    let n = hash(px, fract(frame.time * 5.17)) - 0.5;
    g = g + n * 0.22 * a;
    // vertical scratches, each living a few frames
    let sc = pct(params.scratches);
    let life = floor(f / 3.0);
    for (var k = 0; k < 4; k++) {
        let seed = vec2<f32>(life, f32(k));
        let present = step(1.0 - sc * 0.8, hash(seed, 21.0));
        let x = hash(seed, 23.0);
        let w = 0.0012 + 0.002 * hash(seed, 27.0);
        let line = 1.0 - smoothstep(w, w * 2.0, abs(uv.x - x));
        let broken = step(0.25, vnoise(vec2<f32>(uv.y * 14.0, life + f32(k)), 29.0));
        let bright = step(0.45, hash(seed, 31.0));
        let mark = select(g * 0.25, min(g + 0.45, 1.2), bright > 0.5);
        g = mix(g, mark, line * broken * present * a);
    }
    // dust specks
    let cell = floor(uv * vec2<f32>(40.0, 24.0));
    let dust = step(0.965, hash(cell, f + 41.0)) * step(0.5, vnoise(uv * frame.size * 0.35, f));
    g = mix(g, g * 0.2, dust * 0.7 * a);
    // worn edges
    let d = length(frame_p(uv));
    g = g * (1.0 - 0.6 * a * smoothstep(0.45, 1.05, d));
    return vec4<f32>(vec3<f32>(max(g, 0.0)), c.a);
}
