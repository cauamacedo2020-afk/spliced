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

struct Params { amount: f32, scale: f32, speed: f32 }

fn height_at(p: vec2<f32>, t: f32) -> f32 {
    // ridged noise: creases are the folds where the noise crosses its middle
    let n = fbm(p + vec2<f32>(t * 0.05, -t * 0.03), 5.0);
    let ridge = 1.0 - abs(2.0 * n - 1.0);
    let fine = 1.0 - abs(2.0 * fbm(p * 2.7 + vec2<f32>(-t * 0.02, t * 0.04), 17.0) - 1.0);
    return ridge * 0.7 + fine * 0.3;
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let a = pct(params.amount);
    let sc = mix(2.0, 9.0, pct(params.scale));
    let t = frame.time * pct(params.speed) * 2.0;
    let p = frame_p(uv) * sc;
    let e = 0.06;
    let h = height_at(p, t);
    let hx = height_at(p + vec2<f32>(e, 0.0), t);
    let hy = height_at(p + vec2<f32>(0.0, e), t);
    // a lit relief: light from the top left
    let slope = ((h - hx) + (h - hy)) / e;
    let shade = clamp(slope * 0.35, -1.0, 1.0);
    let paper = 0.78 + 0.22 * h;
    var rgb = c.rgb * mix(1.0, paper, a);
    rgb = rgb * (1.0 + shade * 0.55 * a) + vec3<f32>(max(shade, 0.0) * 0.08 * a);
    let fibre = (hash(floor(uv * frame.size), 3.0) - 0.5) * 0.05 * a;
    rgb = rgb + vec3<f32>(fibre);
    return vec4<f32>(max(rgb, vec3<f32>(0.0)), c.a);
}
