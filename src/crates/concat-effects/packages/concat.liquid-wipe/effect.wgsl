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

struct Params { scale: f32, softness: f32 }

fn transition(uv: vec2<f32>, progress: f32) -> vec4<f32> {
    let p = clamp(progress, 0.0, 1.0);
    let sc = mix(1.5, 6.0, pct(params.scale));
    let n = fbm(frame_p(uv) * sc, 12.0) * 0.75 + fbm(frame_p(uv) * sc * 2.3, 33.0) * 0.25;
    let s = max(pct(params.softness) * 0.25, 0.005);
    let edge = p * (1.0 + 2.0 * s) - s;
    var w = 1.0 - smoothstep(edge - s, edge + s, n);
    w = select(w, 0.0, p <= 0.0);
    w = select(w, 1.0, p >= 1.0);
    let outgoing = from_at(uv);
    let incoming = to_at(uv);
    var rgb = mix(outgoing.rgb, incoming.rgb, w);
    // glossy rim right at the liquid edge
    let rim = (1.0 - smoothstep(0.0, s * 0.8, abs(n - edge))) * step(0.0001, p) * step(p, 0.9999);
    rgb = rgb + vec3<f32>(0.18) * rim;
    return vec4<f32>(rgb, mix(outgoing.a, incoming.a, w));
}
