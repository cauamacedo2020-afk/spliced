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

struct Params { strength: f32, warmth: f32 }

fn transition(uv: vec2<f32>, progress: f32) -> vec4<f32> {
    let p = clamp(progress, 0.0, 1.0);
    let outgoing = from_at(uv);
    let incoming = to_at(uv);
    let bell = sin(p * 3.14159265);
    let burst = pow(max(bell, 0.0), 1.6) * pct(params.strength);
    let d = length(frame_p(uv));
    let radial = 1.0 - smoothstep(0.0, 1.1, d) * 0.55;
    let leak = 0.85 + 0.15 * fbm(frame_p(uv) * 3.0, 5.0);
    let light = clamp(burst * radial * leak * 1.25, 0.0, 1.0);
    let warm = pct(params.warmth);
    let tint = mix(vec3<f32>(1.0), vec3<f32>(1.0, 0.78, 0.5), warm);
    let base = mix(outgoing, incoming, smoothstep(0.35, 0.65, p));
    let lifted = base.rgb + tint * light * (vec3<f32>(1.0) - min(base.rgb, vec3<f32>(1.0))) * 1.2 + tint * light * 0.25;
    return vec4<f32>(lifted, base.a);
}
