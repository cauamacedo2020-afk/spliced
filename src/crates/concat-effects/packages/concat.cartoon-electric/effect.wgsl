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

struct Params { amount: f32, bolts: f32, speed: f32 }

// Distance from p to the jagged bolt k at this crackle step.
fn bolt_distance(p: vec2<f32>, k: f32, step_t: f32) -> f32 {
    let seed = vec2<f32>(step_t, k);
    let x0 = hash(seed, 3.0) * 1.6 - 0.8;
    let tilt = (hash(seed, 5.0) - 0.5) * 0.9;
    var best = 10.0;
    var prev = vec2<f32>(x0, -0.6);
    for (var i = 1; i <= 14; i++) {
        let y = -0.6 + 1.2 * f32(i) / 14.0;
        let jitter = (vnoise(vec2<f32>(f32(i) * 0.9, step_t * 3.0 + k * 7.0), 13.0) - 0.5) * 0.22;
        let next = vec2<f32>(x0 + tilt * (y + 0.6) + jitter, y);
        // segment distance
        let ab = next - prev;
        let h = clamp(dot(p - prev, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
        best = min(best, length(p - prev - ab * h));
        prev = next;
    }
    return best;
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let a = pct(params.amount);
    let rate = mix(3.0, 14.0, pct(params.speed));
    let step_t = floor(frame.time * rate);
    let p = frame_p(uv);
    let count = i32(round(clamp(params.bolts, 1.0, 6.0)));
    var core = 0.0;
    var glow = 0.0;
    for (var k = 0; k < 6; k++) {
        if (k >= count) { break; }
        let on = step(0.35, hash(vec2<f32>(step_t, f32(k)), 17.0));
        let d = bolt_distance(p, f32(k), step_t);
        core = max(core, (1.0 - smoothstep(0.0015, 0.005, d)) * on);
        glow = max(glow, exp(-d * 28.0) * on);
    }
    let flash = glow * 0.12 * a;
    var rgb = c.rgb + vec3<f32>(0.55, 0.75, 1.0) * glow * 0.9 * a + vec3<f32>(flash);
    rgb = mix(rgb, vec3<f32>(1.0, 1.0, 1.0) * 1.6, core * a);
    return vec4<f32>(rgb, c.a);
}
