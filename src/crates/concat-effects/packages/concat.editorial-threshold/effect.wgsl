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

// Editorial Threshold: luma through a smooth step around the threshold,
// two tones only - ink #0a0a0a and paper #f5f5f5 - with toner speckle
// breaking the edge the way a photocopier does.
struct Params { threshold: f32, softness: f32, grain: f32 }

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let l = clamp(luma(c.rgb), 0.0, 1.0);
    let t = mix(0.05, 0.95, pct(params.threshold));
    let s = max(pct(params.softness) * 0.4, 0.002);
    let px = floor(uv * frame.size);
    let toner = (hash(px, floor(frame.time * 12.0) + 3.0) - 0.5) * pct(params.grain) * 0.25;
    let ink = smoothstep(t - s, t + s, l + toner);
    let tone = mix(vec3<f32>(0.0035), vec3<f32>(0.92), ink);
    return vec4<f32>(tone, c.a);
}
