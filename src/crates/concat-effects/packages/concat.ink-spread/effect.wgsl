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

struct Params { amount: f32, spread: f32, speed: f32 }

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let a = pct(params.amount);
    let t = frame.time * mix(0.05, 0.8, pct(params.speed));
    let p = frame_p(uv);
    let warp = vec2<f32>(fbm(p * 3.0 + vec2<f32>(t, 0.0), 2.0), fbm(p * 3.0 + vec2<f32>(5.0, -t), 4.0)) - vec2<f32>(0.5);
    let q = p + warp * 0.22;
    var field = 0.0;
    for (var k = 0; k < 3; k++) {
        let centre = (vec2<f32>(hash(vec2<f32>(f32(k), 1.0), 8.0), hash(vec2<f32>(f32(k), 2.0), 9.0)) - vec2<f32>(0.5)) * vec2<f32>(1.4, 0.8);
        let grow = mix(0.12, 0.75, pct(params.spread)) * (0.75 + 0.25 * sin(t * 1.3 + f32(k) * 2.1));
        let d = length(q - centre) / grow;
        field = max(field, 1.0 - d);
    }
    let fibre = fbm(p * 18.0, 21.0) - 0.5;
    let blot = smoothstep(0.0, 0.12, field + fibre * 0.12);
    let rim = smoothstep(-0.06, 0.0, field + fibre * 0.12) - blot;
    let ink = vec3<f32>(0.004);
    var rgb = mix(c.rgb, ink, blot * a);
    rgb = mix(rgb, c.rgb * 0.35, rim * 0.6 * a);
    return vec4<f32>(rgb, c.a);
}
