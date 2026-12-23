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

struct Params { amount: f32, speed: f32, tone: f32 }

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let a = pct(params.amount);
    let t = frame.time * mix(0.05, 0.6, pct(params.speed));
    let pick = i32(round(clamp(params.tone, 0.0, 2.0)));
    var tint = vec3<f32>(1.0, 0.62, 0.3);
    if (pick == 1) { tint = vec3<f32>(1.0, 0.97, 0.92); }
    if (pick == 2) { tint = vec3<f32>(0.55, 0.75, 1.0); }
    let aspect = frame.size.x / frame.size.y;
    let sweep = 0.5 + 0.5 * sin(t * 0.8);
    // a diagonal band entering from the left edge
    let axis = uv.x * 0.8 + uv.y * 0.35;
    let centre = mix(-0.25, 0.6, sweep);
    let band = exp(-pow((axis - centre) / 0.22, 2.0));
    let streaks = 0.65 + 0.35 * vnoise(vec2<f32>(uv.y * 9.0 + t, t * 0.5), 6.0);
    let edge = 1.0 - smoothstep(0.0, 0.9 * aspect, uv.x * aspect);
    let leak = band * streaks * (0.45 + 0.55 * edge);
    let breathe = 0.85 + 0.15 * sin(t * 1.7);
    return vec4<f32>(c.rgb + tint * leak * breathe * a * 1.1, c.a);
}
