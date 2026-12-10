import 'package:dio/dio.dart';

import '../config/env.dart';
import '../models/song_request.dart';
import '../models/style_choice.dart';
import 'api_errors.dart';
import 'lyrics_provider.dart';
import 'prompt_builder.dart';

/// Lyrics from the Gemini API (generateContent).
class GeminiLyricsProvider implements LyricsProvider {
  GeminiLyricsProvider({Dio? dio, String? apiKey, String? model})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 90),
            ),
          ),
      _apiKey = apiKey ?? Env.geminiApiKey,
      _model = model ?? Env.geminiModel;

  final Dio _dio;
  final String _apiKey;
  final String _model;

  static const _provider = 'Gemini';

  @override
  Future<LyricsResult> writeLyrics({
    required SongRequest request,
    required StyleChoice style,
    String? previousLyrics,
    String? tweak,
  }) async {
    final prompt = PromptBuilder.lyrics(
      r: request,
      style: style,
      previousLyrics: previousLyrics,
      tweak: tweak,
    );
    final raw = await rawPrompt(prompt, temperature: 1.0);
    final fallback = 'Song for ${request.names.trim()}';
    final parsed = PromptBuilder.parseLyrics(raw, fallback);
    if (parsed.lyrics.isEmpty) {
      throw ApiException('Gemini returned empty lyrics. Try Regenerate.');
    }
    return LyricsResult(title: parsed.title, lyrics: parsed.lyrics);
  }

  @override
  Future<String> rawPrompt(String prompt, {double temperature = 0.9}) async {
    if (_apiKey.isEmpty) {
      throw ApiException(
        'GEMINI_API_KEY is missing. Rebuild the app with --dart-define=GEMINI_API_KEY=…',
        retryable: false,
      );
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
        options: Options(
          headers: {
            'x-goog-api-key': _apiKey,
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {'temperature': temperature},
        },
      );
      final data = res.data ?? const {};
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        final block = data['promptFeedback']?['blockReason'];
        throw ApiException(
          block != null
              ? 'Gemini blocked this request ($block). Try changing the details.'
              : 'Gemini returned no lyrics.',
          details: data.toString(),
        );
      }
      final parts =
          (candidates.first['content']?['parts'] as List?) ?? const [];
      final text = parts
          .where((p) => p is Map && p['thought'] != true)
          .map((p) => (p as Map)['text'] as String? ?? '')
          .join()
          .trim();
      if (text.isEmpty) {
        throw ApiException(
          'Gemini returned an empty answer.',
          details: data.toString(),
        );
      }
      return text;
    } catch (e) {
      throw mapDioError(e, _provider);
    }
  }
}
