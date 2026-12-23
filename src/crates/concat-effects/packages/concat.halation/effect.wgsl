// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Jareer Abdullah

// Three passes, each at a quarter of the layer's pixels both ways or, where
// the radius is wide, fewer (the manifest's shrink, max(4, radius * 1.5),
// rounded down to a power of two):
//
//  - `light` takes the picture's own light where it is bright, premultiplied
//    by alpha, as the average of the block of the layer's pixels it covers:
//    sixteen bilinear fetches spread across the block, each the mean of a
//    2x2;
//  - `blur_h` and `blur_v` blur that light with one Gaussian, the same width
//    both ways, so a highlight's halo is round.
//
// The last pass reads the bloom's luminance and lays the tint on with it,
// graded in the display encoding, where the halo of a film burn is judged
// and where 1.0 is white.
//
// What a frame costs is held whatever the knobs and the layer's size: the
// threshold and the display encoding are worked out once per layer pixel in
// `light`, not once per tap, and each blur takes `TAPS` (17) fetches a
// pixel, in a loop whose bound is that constant. The taps are spread evenly
// across three sigmas either side of the pixel, never closer than a pixel,
// and each is weighed by the Gaussian at its own distance, so the blur keeps
// its width at any radius and a flat picture still comes through as it was.
// The passes shrink further as the radius grows, which keeps the Gaussian
// narrow in the passes' own pixels (a sigma of a few pixels), so neighbouring
// taps sit about a pixel or two apart and the bilinear reads fill the gaps.
// Halation 3 kept the passes at a quarter and read every pixel of the
// Gaussian, with loops that ran to 256 iterations and left them by a break:
// up to about 245 fetches a pixel in each blur at 4K with the radius at its
// widest, and a loop bound the compiler cannot see through. Windows CI's
// Direct3D 12 software adapter (WARP) lost its device drawing it, even for a
// sixteen-pixel trial and alone in a process of its own.
//
// A picture of one colour comes through both blurs as it went in, so its
// halo is the light of any one of its pixels: the closed form the probes in
// `fixtures.toml` are worked from.

struct Params {
    threshold: f32,
    radius: f32,
    amount: f32,
    tint: f32,
}

/// How far the taps reach, in sigmas: all but 0.27 % of the Gaussian.
const REACH: f32 = 3.0;

/// How many fetches `light` makes across and down the block it averages.
const LIGHT_SIDE: i32 = 4;

/// The knobs as the passes use them, each first held to the range the
/// manifest declares, since a project edited by hand or a call through the
/// API may carry any number: the threshold as a display level, the radius
/// in percent, the amount as the scale on the halo, the tint in percent.
struct Knobs {
    onset: f32,
    radius: f32,
    gain: f32,
    tint: f32,
}

fn knobs() -> Knobs {
    let onset = clamp(params.threshold, 20.0, 95.0) / 100.0;
    let radius = clamp(params.radius, 4.0, 60.0);
    let gain = clamp(params.amount, 0.0, 100.0) * 0.016;
    let tint = clamp(params.tint, -100.0, 100.0);
    return Knobs(onset, radius, gain, tint);
}

/// The Gaussian of sigma `sigma` at a distance `gap` from its middle,
/// unscaled: 1 at the middle.
fn weight(gap: f32, sigma: f32) -> f32 {
    let z = gap / sigma;
    return exp(-0.5 * z * z);
}

/// What of a colour `c` (straight alpha) glows: its light in the working
/// space, negative channels and all, times its alpha and times how far its
/// level has opened the gate. The level is the colour's display brightness,
/// its negative channels counted as none, times its alpha; the gate opens
/// along a smoothstep from the threshold to a quarter above it, never past
/// white. Alpha comes in twice, so a half-clear pixel gives a quarter of the
/// light, and often none at all once its level falls under the threshold.
fn bright(c: vec4<f32>) -> vec4<f32> {
    let onset = knobs().onset;
    let level = luma(to_display(max(c.rgb, vec3<f32>(0.0)))) * c.a;
    let gate = smoothstep(onset, min(onset + 0.25, 1.0), level) * c.a;
    return vec4<f32>(c.rgb * gate, gate);
}

/// The bright light of the block of layer pixels under `uv`, the block one
/// pixel of this pass covers: `LIGHT_SIDE` x `LIGHT_SIDE` bilinear fetches,
/// spread evenly across the block, each the mean of a 2x2. At a quarter
/// size the block is 4x4 and the sixteen fetches cover it evenly, much as
/// Halation 3's four did; where the pass is shrunk
/// further they spread with the block, so none of it is skipped. The block
/// is measured from how far `uv` moves from one pixel of the pass to the
/// next, across and down; where that cannot be told, the block is taken as
/// 4x4.
fn light(uv: vec2<f32>) -> vec4<f32> {
    let px = texel();
    let step = vec2<f32>(length(dpdx(uv)), length(dpdy(uv))) * frame.size;
    var block = vec2<f32>(4.0);
    if (all(step > vec2<f32>(0.0))) {
        block = max(step, vec2<f32>(1.0));
    }
    var sum = vec4<f32>(0.0);
    for (var y = 0; y < LIGHT_SIDE; y++) {
        for (var x = 0; x < LIGHT_SIDE; x++) {
            let share = (vec2<f32>(f32(x), f32(y)) + 0.5) / f32(LIGHT_SIDE) - 0.5;
            sum += bright(sample(uv + share * block * px));
        }
    }
    return sum / f32(LIGHT_SIDE * LIGHT_SIDE);
}

/// The Gaussian's sigma in the light's pixels: `params.radius` as a share
/// of the layer's height, so a halo reads the same on a phone and a 4K cut.
/// A quarter of the radius, so the default 22 % is a sigma of 5.5 % of the
/// height - about 59 pixels on a 1080p layer - however far the passes are
/// shrunk, since `rows` is counted in their pixels.
fn sigma_of(rows: f32) -> f32 {
    return max(knobs().radius / 100.0 * rows * 0.25, 0.5);
}

/// The taps a blur pass takes along its line: a fixed count, so a blur's
/// loop is the same short, constant one on every layer and every adapter.
const TAPS: i32 = 17;

/// Where tap `i` of `TAPS` falls, as a share of the reach either side of
/// the middle: -1 at the first, 0 at the middle, 1 at the last.
fn tap_share(i: i32) -> f32 {
    return f32(i) / f32(TAPS - 1) * 2.0 - 1.0;
}

/// How far apart neighbouring taps sit, in pixels, for a Gaussian of sigma
/// `s`: the `TAPS` taps span `REACH` sigmas either side of the middle.
/// Never under one pixel, so a narrow Gaussian is read densely about its
/// middle and the outer taps, past its reach, weigh next to nothing.
fn tap_step(s: f32) -> f32 {
    return max(2.0 * REACH * s / f32(TAPS - 1), 1.0);
}

/// The light weighed along its row about `uv`: `TAPS` bilinear fetches
/// spread across the Gaussian, each weighed by the Gaussian of sigma `s`.
fn blur_h(uv: vec2<f32>) -> vec4<f32> {
    let size = 1.0 / light_texel();
    let s = sigma_of(size.y);
    let step = tap_step(s);
    var acc = vec4<f32>(0.0);
    var mass = 0.0;
    for (var i = 0; i < TAPS; i++) {
        let gap = tap_share(i) * (f32(TAPS - 1) * 0.5) * step;
        let w = weight(gap, s);
        acc += light_at(uv + vec2<f32>(gap / size.x, 0.0)) * w;
        mass += w;
    }
    return acc / mass;
}

/// `blur_h` weighed down its column about `uv`, the same Gaussian.
fn blur_v(uv: vec2<f32>) -> vec4<f32> {
    let size = 1.0 / blur_h_texel();
    let s = sigma_of(size.y);
    let step = tap_step(s);
    var acc = vec4<f32>(0.0);
    var mass = 0.0;
    for (var i = 0; i < TAPS; i++) {
        let gap = tap_share(i) * (f32(TAPS - 1) * 0.5) * step;
        let w = weight(gap, s);
        acc += blur_h_at(uv + vec2<f32>(0.0, gap / size.y)) * w;
        mass += w;
    }
    return acc / mass;
}

/// The halo's colour at a Tint of `t`, -100 to 100: full red always, with
/// green and blue rising from a deep red through red-orange to orange.
fn rim_colour(t: f32) -> vec3<f32> {
    let s = t / 100.0;
    return vec3<f32>(1.0, 0.42 + 0.30 * s, 0.16 + 0.12 * s);
}

/// The layer with its halo added in the display encoding: the bloom's
/// luminance, tinted and scaled by the amount, on top of the pixel's own
/// encoded colour. The pixel keeps its alpha, so the halo never shows past
/// the layer's own coverage.
fn effect(spot: vec2<f32>) -> vec4<f32> {
    let k = knobs();
    let own = sample(spot);
    let bloom = luma(blur_v_at(spot).rgb) * k.gain;
    let lifted = to_display(own.rgb) + rim_colour(k.tint) * bloom;
    return vec4<f32>(from_display(lifted), own.a);
}
