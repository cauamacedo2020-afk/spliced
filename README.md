<p align="center">
  <img src="assets/icons/spliced_logo_256.png" alt="Spliced" width="100" />
</p>

<h1 align="center">Spliced</h1>
<p align="center"><b>A free, open-source desktop video editor with an Editorial black-and-paper look.</b></p>

## About

Spliced is a native desktop video editor for **Windows and macOS**. It has an Editorial black-and-paper interface, a red timeline playhead and a library of **170 effects**: 58 filters, 54 visual effects, 32 transitions and 26 sound effects.

Everything runs on your machine: no watermark, no account, no subscription, no upload. The AI models for captions, voices and background removal download once and work offline after that.

Website: [spliced.privateui.cloud](https://spliced.privateui.cloud/)

## Highlights

- **Cut fast, cut exact.** Split, trim, ripple, multi-track and multi-timeline editing, with a magnetic timeline if you want it.
- **170 effects.** Filters, visual effects, transitions and sound effects, all live in the preview.
- **Keyframes and speed ramps.** Position, scale, rotation, opacity, volume and effect parameters, with a curve editor.
- **Titles and shapes.** Fonts, stroke, shadow, gradients and presets for many scripts.
- **Auto-captions, voice isolation and text-to-speech.** Local AI models, offline after download.
- **Background removal, chroma key and masks.**
- **Export.** H.264, HEVC and AV1 on your computer's own encoder, up to 4K 60.
- **Light on memory.** Adaptive frame cache, automatic proxies for 4K footage and local AI models unloaded when idle.
- **Scriptable.** A built-in MCP server for AI agents and a JSON-RPC API for scripts.

## Download

Installers for Windows (`.exe` / `.msi`) and macOS (`.dmg`) are on the [Releases](https://github.com/cauamacedo2020-afk/spliced/releases) page.

## Build from source

You need Rust (see `rust-version` in `src/Cargo.toml`), the FFmpeg 7+ development libraries, cmake and a C++ compiler.

- **macOS:** `brew install ffmpeg`
- **Windows:** unpack a BtbN `win64-gpl-shared` FFmpeg build and point `FFMPEG_DIR` at it

Then:

```sh
git clone https://github.com/cauamacedo2020-afk/spliced.git
cd spliced/src
cargo run -p concat          # the editor window
```

Other useful commands:

```sh
cargo build --profile app -p concat   # the shipping binary
cargo test                            # run the test suite
cargo fmt --check && cargo clippy --all-targets -- -D warnings   # what CI checks
```

## License

Spliced is free software under [AGPL-3.0-or-later](LICENSE).

Spliced is a fork of Concat (https://github.com/jub0t/concat), © Jareer Abdullah, licensed under AGPL-3.0-or-later.
