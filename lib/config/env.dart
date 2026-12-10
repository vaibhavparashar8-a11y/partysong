/// Build-time configuration. Values come from `--dart-define` only.
///
/// Never hardcode keys here. See README.md for the build command.
class Env {
  Env._();

  static const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const openRouterApiKey = String.fromEnvironment('OPENROUTER_API_KEY');

  /// Gemini model used for lyrics. Checked against ai.google.dev on 2026-12-10.
  static const geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.8-flash',
  );

  /// OpenRouter music model. Checked against openrouter.ai on 2026-12-10.
  static const lyriaModel = String.fromEnvironment(
    'LYRIA_MODEL',
    defaultValue: 'google/lyria-3-pro-preview:free',
  );

  /// Short 30 second clip model, handy for quick tests on the debug screen.
  static const lyriaClipModel = String.fromEnvironment(
    'LYRIA_CLIP_MODEL',
    defaultValue: 'google/lyria-3-clip-preview:free',
  );

  static bool get hasGeminiKey => geminiApiKey.isNotEmpty;
  static bool get hasOpenRouterKey => openRouterApiKey.isNotEmpty;

  static String mask(String key) {
    if (key.isEmpty) return '(missing)';
    if (key.length <= 8) return '****';
    return '${key.substring(0, 4)}…${key.substring(key.length - 4)}';
  }
}
