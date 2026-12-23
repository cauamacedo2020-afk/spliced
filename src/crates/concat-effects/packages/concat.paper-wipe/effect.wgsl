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

struct Params { roughness: f32, direction: f32 }

fn transition(uv: vec2<f32>, progress: f32) -> vec4<f32> {
    let p = clamp(progress, 0.0, 1.0);
    var u = uv;
    if (round(params.direction) > 0.5) { u.x = 1.0 - uv.x; }
    let rough = pct(params.roughness);
    let tear = (fbm(vec2<f32>(u.y * 6.0, 0.5), 4.0) - 0.5) * 0.35 * rough
        + (vnoise(vec2<f32>(u.y * 40.0, 2.0), 9.0) - 0.5) * 0.05 * rough;
    let lip = 0.025;
    let edge = mix(-0.25, 1.25, p) + tear;
    let outgoing = from_at(uv);
    let incoming = to_at(uv);
    let revealed = 1.0 - smoothstep(edge - 0.003, edge + 0.003, u.x);
    var rgb = mix(outgoing.rgb, incoming.rgb, revealed);
    // pale torn lip on the incoming side, shadow just ahead of it on the outgoing side
    let on_lip = smoothstep(edge - lip, edge - lip * 0.4, u.x) * (1.0 - smoothstep(edge - 0.004, edge, u.x));
    let shadow = smoothstep(edge, edge + 0.004, u.x) * (1.0 - smoothstep(edge, edge + lip * 2.5, u.x));
    let inside = step(0.0001, p) * step(p, 0.9999);
    rgb = mix(rgb, vec3<f32>(0.9, 0.88, 0.84), on_lip * 0.85 * inside);
    rgb = rgb * (1.0 - shadow * 0.45 * inside);
    return vec4<f32>(rgb, mix(outgoing.a, incoming.a, revealed));
}
