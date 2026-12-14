# Cactus AI integration

AVES Plus intends to use Cactus as its primary **on-device AI runtime**. Ordinary
gallery operations (browsing, albums, favorites, playback, file operations and
metadata display) remain independent of AI and continue to work offline.

## Current integration state

- [x] Define a stable app-facing runtime contract in
  `lib/services/ai/cactus_runtime.dart`.
- [ ] Pin one Cactus engine release and generate its matching Flutter FFI
  bindings.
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

Cactus publishes more than one integration surface. Do not treat them as
interchangeable:

- The published `cactus` Flutter package is version 1.3.0 and its source
  repository is archived. Its API documentation describes an older plugin
  surface (for example, `CactusLM`, `CactusSTT` and `CactusRAG`).
- The versioned Cactus 2.2.2 Flutter guide documents direct Dart FFI bindings
  to `cactus_engine.h`, built with `cactus build --android`.
- The current main Cactus repository identifies itself as Cactus 4.x and
  documents a newer Python API. Its current README does not establish that the
  older Flutter binding or its generated ABI is compatible with Cactus 4.x.

Therefore AVES Plus must pin and integrate one explicitly selected engine
generation. Do not add `cactus: ^1.3.0`, copy bindings from the archived
plugin, or combine Cactus 2.2.2 bindings with Cactus 4.x binaries.

**Current decision:** use the maintained engine generation only after Cactus
documents or supplies a supported Android/Flutter binding for that exact
release. If the only usable Flutter route remains the 2.2.2 FFI guide, treat it
as a deliberately pinned legacy-engine integration and validate its support
status before shipping. No Cactus generation is currently bundled.

## Native integration requirements

The current Cactus Flutter documentation describes direct Dart FFI integration:

1. Build the engine from the Cactus source at a pinned release using
   `cactus build --android`.
2. Place the resulting `libcactus_engine.so` in
   `android/app/src/main/jniLibs/arm64-v8a/`.
3. Copy the matching generated `cactus.dart` bindings into the Dart source
   tree and add the `ffi` package dependency.
4. Verify the exported ABI and model format against the exact pinned engine
   release before implementing the adapter.

Do not copy bindings from an older Cactus release or mix them with a newer
shared library. The archived third-party Flutter plugin is not the integration
target.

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
