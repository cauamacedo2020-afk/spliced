// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Jareer Abdullah and Concat contributors
// SPDX-FileCopyrightText: 2026 Spliced contributors


// Deep Glow: bright light above the threshold, quarter-size, blurred with a
// wide Gaussian across and down (bounded like concat.halation), then added
// back with a soft warm tint toward the glow's fringe.
struct Params { amount: f32, threshold: f32, radius: f32 }

const REACH: f32 = 3.0;
const MOST_PAIRS: i32 = 256;

fn weight(gap: f32, sigma: f32) -> f32 {
    let z = gap / sigma;
    return exp(-0.5 * z * z);
}

fn bright(c: vec4<f32>) -> vec4<f32> {
    let onset = clamp(params.threshold, 10.0, 95.0) / 100.0;
    let level = luma(to_display(max(c.rgb, vec3<f32>(0.0)))) * c.a;
    let gate = smoothstep(onset, min(onset + 0.2, 1.0), level) * c.a;
    return vec4<f32>(c.rgb * gate, gate);
}

fn light(uv: vec2<f32>) -> vec4<f32> {
    let px = texel();
    var sum = vec4<f32>(0.0);
    for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
            sum += bright(sample(uv + vec2<f32>(f32(2 * x - 1), f32(2 * y - 1)) * px));
        }
    }
    return sum * 0.25;
}

fn sigma_of(rows: f32) -> f32 {
    return max(clamp(params.radius, 4.0, 100.0) / 100.0 * rows * 0.45, 0.5);
}

fn blur_h(uv: vec2<f32>) -> vec4<f32> {
    let size = 1.0 / light_texel();
    let s = sigma_of(size.y);
    let pairs = min(i32(ceil(REACH * s)) + 1, MOST_PAIRS);
    let centre = uv.x * size.x;
    let first = floor(centre - f32(pairs) + 0.5) + 0.5;
    var acc = vec4<f32>(0.0);
    var mass = 0.0;
    for (var n = 0; n < MOST_PAIRS; n++) {
        if (n >= pairs) { break; }
        let a = first + 2.0 * f32(n);
        let wa = weight(a - centre, s);
        let wb = weight(a + 1.0 - centre, s);
        let w = wa + wb;
        if (w > 0.0) {
            acc += light_at(vec2<f32>((a + wb / w) / size.x, uv.y)) * w;
            mass += w;
        }
    }
    if (mass <= 0.0) { return light_at(uv); }
    return acc / mass;
}

fn blur_v(uv: vec2<f32>) -> vec4<f32> {
    let size = 1.0 / blur_h_texel();
    let s = sigma_of(size.y);
    let pairs = min(i32(ceil(REACH * s)) + 1, MOST_PAIRS);
    let centre = uv.y * size.y;
    let first = floor(centre - f32(pairs) + 0.5) + 0.5;
    var acc = vec4<f32>(0.0);
    var mass = 0.0;
    for (var n = 0; n < MOST_PAIRS; n++) {
        if (n >= pairs) { break; }
        let a = first + 2.0 * f32(n);
        let wa = weight(a - centre, s);
        let wb = weight(a + 1.0 - centre, s);
        let w = wa + wb;
        if (w > 0.0) {
            acc += blur_h_at(vec2<f32>(uv.x, (a + wb / w) / size.y)) * w;
            mass += w;
        }
    }
    if (mass <= 0.0) { return blur_h_at(uv); }
    return acc / mass;
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let own = sample(uv);
    let a = clamp(params.amount, 0.0, 100.0) / 100.0;
    let bloom = blur_v_at(uv).rgb;
    let wide = blur_v_at(uv);
    let halo = luma(wide.rgb);
    // core of the bloom keeps the light's colour; its fringe warms slightly
    let tint = mix(vec3<f32>(1.0), vec3<f32>(1.0, 0.86, 0.72), smoothstep(0.0, 0.3, halo) * (1.0 - smoothstep(0.3, 1.0, halo)));
    let glow = bloom * tint;
    let base = own.rgb;
    let screened = vec3<f32>(1.0) - (vec3<f32>(1.0) - min(base, vec3<f32>(1.0))) * (vec3<f32>(1.0) - min(glow, vec3<f32>(1.0))) + max(base - vec3<f32>(1.0), vec3<f32>(0.0)) + max(glow - vec3<f32>(1.0), vec3<f32>(0.0));
    return vec4<f32>(mix(base, screened + glow * 0.35, a), own.a);
}
