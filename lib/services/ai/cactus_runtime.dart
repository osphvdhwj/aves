/// Contract for the on-device Cactus engine used by AVES Plus AI features.
///
/// This file deliberately contains no fake/native-less implementation. The
/// concrete FFI adapter must only be added together with the matching Cactus
/// engine binary and generated bindings for the same Cactus release.
enum CactusRuntimeState {
  unavailable,
  ready,
  modelNotLoaded,
  loading,
  error,
}

enum CactusCapability {
  textGeneration,
  vision,
  embeddings,
  speech,
}

class CactusRuntimeStatus {
  const CactusRuntimeStatus({
    required this.state,
    this.message,
    this.availableCapabilities = const {},
  });

  final CactusRuntimeState state;
  final String? message;
  final Set<CactusCapability> availableCapabilities;

  bool get isReady => state == CactusRuntimeState.ready;
}

/// Stable app-facing interface; AI features must depend on this contract
/// rather than importing Cactus FFI symbols directly.
abstract interface class CactusRuntime {
  Future<CactusRuntimeStatus> getStatus();

  /// Initialize the native engine. This must not download model files.
  Future<void> initialize();

  /// Generate a response from a local model directory.
  ///
  /// [messages] uses the Cactus chat-message JSON shape. Image paths, when
  /// supported by the selected model, are supplied in the relevant message.
  /// Implementations must never upload message contents or media implicitly.
  Future<String> complete({
    required String modelPath,
    required String messagesJson,
  });

  Future<void> dispose();
}
