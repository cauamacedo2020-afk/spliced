// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Jareer Abdullah and Concat contributors

//! Spliced's Editorial P&B theme: the palette tokens and their contrast.
//!
//! Reads the palette files as text, so it checks what the window is built
//! from without opening a window.

use std::collections::BTreeSet;
use std::path::PathBuf;

fn theme(file: &str) -> String {
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("ui/theme")
        .join(file);
    std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("{}: {e}", path.display()))
}

fn tokens(source: &str) -> Vec<String> {
    source
        .lines()
        .filter_map(|line| {
            let line = line.trim();
            line.strip_prefix("out property <color> ")
                .and_then(|rest| rest.split(':').next())
                .map(|name| name.trim().to_owned())
        })
        .collect()
}

fn colour(source: &str, token: &str) -> [f64; 3] {
    let prefix = format!("out property <color> {token}: #");
    let line = source
        .lines()
        .map(str::trim)
        .find(|line| line.starts_with(&prefix))
        .unwrap_or_else(|| panic!("no token {token}"));
    let hex = &line[prefix.len()..prefix.len() + 6];
    let c = |i: usize| u8::from_str_radix(&hex[i..i + 2], 16).unwrap() as f64 / 255.0;
    [c(0), c(2), c(4)]
}

fn luminance([r, g, b]: [f64; 3]) -> f64 {
    let lin = |c: f64| {
        if c <= 0.04045 {
            c / 12.92
        } else {
            ((c + 0.055) / 1.055).powf(2.4)
        }
    };
    0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
}

fn contrast(a: [f64; 3], b: [f64; 3]) -> f64 {
    let (x, y) = (luminance(a), luminance(b));
    let (hi, lo) = if x > y { (x, y) } else { (y, x) };
    (hi + 0.05) / (lo + 0.05)
}

#[test]
fn the_palettes_are_editorial_black_and_paper() {
    let dark = theme("dark.slint");
    let light = theme("light.slint");
    for (token, value) in [
        ("well", "#0a0a0a;"),
        ("fg", "#f5f5f5;"),
        ("page", "#050505;"),
    ] {
        assert!(
            dark.contains(&format!("property <color> {token}: {value}")),
            "dark.slint {token} is not {value}"
        );
    }
    for (token, value) in [
        ("panel", "#f5f5f5;"),
        ("fg", "#0a0a0a;"),
        ("stage", "#000000;"),
    ] {
        assert!(
            light.contains(&format!("property <color> {token}: {value}")),
            "light.slint {token} is not {value}"
        );
    }
}

#[test]
fn both_palettes_declare_the_same_79_tokens_in_the_same_order() {
    let dark = tokens(&theme("dark.slint"));
    let light = tokens(&theme("light.slint"));
    assert_eq!(dark.len(), 79);
    assert_eq!(dark, light);
    let unique: BTreeSet<_> = dark.iter().collect();
    assert_eq!(unique.len(), 79);
}

#[test]
fn text_contrast_holds_in_both_palettes() {
    for file in ["dark.slint", "light.slint"] {
        let s = theme(file);
        let panel = colour(&s, "panel");
        let fg = contrast(colour(&s, "fg"), panel);
        let dim = contrast(colour(&s, "fg-dim"), panel);
        assert!(fg >= 7.0, "{file}: fg on panel is {fg:.2}:1");
        assert!(fg >= 17.0, "{file}: fg on panel is {fg:.2}:1, under 17:1");
        assert!(dim >= 4.5, "{file}: fg-dim on panel is {dim:.2}:1");
        println!("{file}: fg/panel {fg:.2}:1, fg-dim/panel {dim:.2}:1");
    }
}

#[test]
fn the_shape_and_motion_tokens_are_spliceds() {
    let s = theme("theme.slint");
    for needle in [
        "out property <length> r-xs: 0px;",
        "out property <length> r-sm: 0px;",
        "out property <duration> motion-close: 150ms;",
        "out property <duration> motion-open: 250ms;",
        "cubic-bezier(0.22, 1, 0.36, 1)",
        "out property <string> font: \"Inter\";",
    ] {
        assert!(s.contains(needle), "theme.slint lacks {needle}");
    }
}
