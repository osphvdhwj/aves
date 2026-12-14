# Cactus AI integration

AVES Plus intends to use Cactus as its primary **on-device AI runtime**. Ordinary
gallery operations (browsing, albums, favorites, playback, file operations and
metadata display) remain independent of AI and continue to work offline.

## Licensing gate

The current `cactus-compute/engine` repository uses a custom source-available
license, not the Apache-2.0 license stated by the separate Python package
repository. Its grant is limited to personal, educational, research or
non-commercial use, qualifying smaller organizations, educational institutions
and qualifying nonprofits. Other users or organizations must obtain a
commercial license from Cactus Compute.

Project direction: AVES Plus is intended to remain free, with no paid features
or commercial monetization planned. This aligns more closely with the engine's
personal/non-commercial grant, but does not by itself prove every redistribution
condition is met. Before bundling or distributing the engine, preserve its
license and copyright notices and confirm that the app's actual use and
redistribution fit the grant. Do not describe the native engine as unrestricted
open source or assume that the Python package's license applies to the engine.

## Current integration state

- [x] Define a stable app-facing runtime contract in
  `lib/services/ai/cactus_runtime.dart`.
- [x] Pin the Cactus engine source revision and vendor its matching Flutter FFI
  binding.
- [ ] Build and package the Android `arm64-v8a` native engine.
- [ ] Add model catalogue, download/resume, integrity verification and storage
  management.
- [ ] Add explicit model loading/unloading and memory-pressure handling.
- [ ] Connect AI search, image understanding, OCR and smart collections.
- [ ] Add privacy controls and tests for offline/no-network behavior.

The runtime contract is not an active engine yet. AI features must not report
Cactus as ready until the native library and a compatible local model are
present and initialization succeeds.

## SDK generation and compatibility decision

The archived `cactus-flutter` GitHub plugin is an older wrapper and is not the
integration target. The current Cactus documentation at
`https://docs.cactuscompute.com/latest/flutter/` documents a direct Dart FFI
binding for Android, iOS and macOS. It documents the current engine build
command (`cactus build --android`), the `libcactus_engine.so` output, the
Dart `cactus.dart` binding, and the `ffi` dependency.

The maintained engine source is in the separate `cactus-compute/engine` repository. AVES Plus pins commit `11df05f10796132dc700c30fc41d874ea987db5f` (2026-12-03) and vendors the matching `bindings/flutter/cactus.dart` file at `lib/services/ai/cactus_ffi.dart`. The upstream Android ARM64 build script and `cactus-engine/cactus_engine.h` are part of the same pinned revision. Do not update the binding independently of the native library. The latest Flutter guide exposes the engine API directly, including
`cactusInit`, `cactusComplete`, `cactusDestroy`, multimodal messages,
embeddings/vector index APIs and speech functions. The current docs also list
Flutter as a supported binding. Therefore, AVES Plus can proceed with the
documented current Flutter FFI path; it does not need the archived pub plugin.

**Important:** the Cactus Python package's README is not the Flutter binding
specification. Use the current Flutter guide and its matching engine release
as the source of truth. Do not mix generated bindings or native libraries from
different releases. The Dart FFI binding and `ffi` package dependency are now in the app source. The Android `.so` is intentionally not committed yet: build it from the pinned source revision with its Android build script, then package it under `android/app/src/main/jniLibs/arm64-v8a/libcactus_engine.so`. Do not import or initialize the binding in app startup until that native library is included; the upstream binding opens the shared library when its Dart library is loaded.

## Building the Android native library

From a Linux or macOS build host with Git, CMake and the Android NDK installed,
run:

```bash
bash scripts/build_cactus_android.sh
```

The script checks out the pinned engine commit in a temporary directory, verifies
that its license matches `third_party/cactus-engine/LICENSE`, runs that
revision's upstream `android/build.sh`, and copies the resulting
`libcactus_engine.so` into
`android/app/src/main/jniLibs/arm64-v8a/`. The upstream script currently builds
only `arm64-v8a`; other ABIs are not supported by this integration yet. The
native library is a build output and is intentionally not checked into Git.

This script has been added but has not yet been executed in the project build
environment. Native packaging and device inference remain unverified.

## Model and privacy policy

- Download model weights only after the user chooses to install a model.
- Keep model files outside the APK so app updates do not redownload them.
- Show model size, required free storage and supported capabilities before
  download.
- Verify completed downloads before making a model selectable.
- Run inference locally by default; no cloud fallback or media upload without
  a separate, explicit user opt-in.
- Do not use personal gallery content to train or fine-tune a model by default.
- Unload models when AI is not in use and handle Android memory pressure.
- AI failure must never block normal gallery browsing or media playback.

## Planned feature routing

| AVES Plus feature | Required local capability |
| --- | --- |
| Ask AI | Text generation and tool calling |
| Natural-language media search | Text understanding plus local media index |
| Scene/object understanding | Vision |
| Semantic search | Image/text embeddings |
| Documents and receipts | Vision/OCR plus structured extraction |
| Voice search | Speech recognition plus text understanding |
| Smart collections | Text generation/tool calling and deterministic filters |

A capability is enabled only when the selected installed model actually
supports it. Do not infer vision, OCR or embedding support from the presence of
a text model.
