import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/env.dart';
import 'api_errors.dart';
import 'music_provider.dart';
import 'prompt_builder.dart';

/// Music from Google's Lyria 3 via OpenRouter chat completions.
///
/// OpenRouter returns generated audio as base64 inside the chat completion
/// (streamed in `choices[0].delta.audio.data`, or in the final message).
/// The exact shape for Lyria isn't documented yet, so this parser is
/// deliberately tolerant: it collects base64 audio from any `audio` object
/// or `data:audio/...;base64,` URL it finds, then sniffs the file type.
class OpenRouterLyriaProvider implements MusicProvider {
  OpenRouterLyriaProvider({Dio? dio, String? apiKey, String? model})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://openrouter.ai/api/v1',
              connectTimeout: const Duration(seconds: 30),
              // Full songs can take a few minutes.
              receiveTimeout: const Duration(minutes: 5),
            ),
          ),
      _apiKey = apiKey ?? Env.openRouterApiKey,
      _model = model ?? Env.lyriaModel;

  final Dio _dio;
  final String _apiKey;
  final String _model;

  static const _provider = 'OpenRouter (Lyria)';

  @override
  Future<GeneratedAudio> generate(
    MusicJob job, {
    void Function(String status)? onStatus,
  }) {
    final prompt = PromptBuilder.music(
      r: job.request,
      style: job.style,
      title: job.title,
      lyrics: job.lyrics,
    );
    return rawPrompt(prompt, onStatus: onStatus);
  }

  @override
  Future<GeneratedAudio> rawPrompt(
    String prompt, {
    String? model,
    void Function(String status)? onStatus,
  }) async {
    if (_apiKey.isEmpty) {
      throw ApiException(
        'OPENROUTER_API_KEY is missing. Rebuild the app with --dart-define=OPENROUTER_API_KEY=…',
        retryable: false,
      );
    }
    final useModel = model ?? _model;
    try {
      return await _request(prompt, useModel, onStatus, withAudioFormat: false);
    } on DioException catch (e) {
      final body = await _readErrorBody(e);
      // Some audio models insist on an explicit output format.
      if (e.response?.statusCode == 400) {
        onStatus?.call('Retrying with explicit audio format…');
        try {
          return await _request(
            prompt,
            useModel,
            onStatus,
            withAudioFormat: true,
          );
        } on DioException catch (e2) {
          final body2 = await _readErrorBody(e2);
          throw mapDioError(e2, _provider, body: '$body2\n(first try: $body)');
        } catch (e2) {
          throw mapDioError(e2, _provider);
        }
      }
      throw mapDioError(e, _provider, body: body);
    } catch (e) {
      throw mapDioError(e, _provider);
    }
  }

  Future<String> _readErrorBody(DioException e) async {
    final data = e.response?.data;
    if (data is ResponseBody) {
      try {
        return await utf8.decodeStream(data.stream.cast<List<int>>());
      } catch (_) {
        return '';
      }
    }
    return data?.toString() ?? '';
  }

  Future<GeneratedAudio> _request(
    String prompt,
    String model,
    void Function(String status)? onStatus, {
    required bool withAudioFormat,
  }) async {
    onStatus?.call('Sending to $model…');
    final res = await _dio.post<ResponseBody>(
      '/chat/completions',
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
          'X-Title': 'PartySong',
        },
      ),
      data: {
        'model': model,
        'modalities': ['text', 'audio'],
        if (withAudioFormat) 'audio': {'format': 'pcm16'},
        'stream': true,
        'messages': [
          {'role': 'user', 'content': prompt},
        ],
      },
    );

    final deltaChunks = <String>[];
    final finalChunks = <String>[];
    final textOut = StringBuffer();
    final rawSample = StringBuffer();
    String? declaredFormat;
    var events = 0;

    final lines = res.data!.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    var buffer = '';
    await for (final line in lines) {
      if (rawSample.length < 1500) {
        rawSample.writeln(
          line.length > 300 ? '${line.substring(0, 300)}…' : line,
        );
      }
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith(':')) continue;
      String payload;
      if (trimmed.startsWith('data:')) {
        payload = trimmed.substring(5).trim();
      } else {
        // Not SSE: probably a plain JSON body. Accumulate it.
        buffer += line;
        continue;
      }
      if (payload == '[DONE]') break;
      Map<String, dynamic> json;
      try {
        json = jsonDecode(payload) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      events++;
      if (events % 10 == 0) onStatus?.call('Receiving audio… ($events chunks)');
      _checkError(json);
      _collect(
        json,
        deltaChunks,
        finalChunks,
        textOut,
        (f) => declaredFormat ??= f,
      );
    }
    if (buffer.isNotEmpty) {
      try {
        final json = jsonDecode(buffer) as Map<String, dynamic>;
        _checkError(json);
        _collect(
          json,
          deltaChunks,
          finalChunks,
          textOut,
          (f) => declaredFormat ??= f,
        );
      } catch (e) {
        if (e is ApiException) rethrow;
      }
    }

    final chunks = deltaChunks.isNotEmpty ? deltaChunks : finalChunks;
    if (chunks.isEmpty) {
      throw ApiException(
        'The music model replied but sent no audio. '
        '${textOut.isNotEmpty ? 'It said: "${_short(textOut.toString())}"' : ''}',
        details: rawSample.toString(),
      );
    }

    final bytes = _decodeChunks(chunks);
    final detected = _sniff(bytes, declaredFormat);
    final info =
        'model=$model, events=$events, chunks=${chunks.length} '
        '(${deltaChunks.isNotEmpty ? 'streamed delta' : 'final message'}), '
        'bytes=${bytes.length}, declaredFormat=${declaredFormat ?? '-'}, '
        'detected=${detected.$2}\n--- first lines ---\n$rawSample';
    return GeneratedAudio(
      bytes: detected.$1,
      extension: detected.$3,
      debugInfo: info,
    );
  }

  void _checkError(Map<String, dynamic> json) {
    final err = json['error'];
    if (err is Map) {
      final code = err['code'];
      final msg = err['message']?.toString() ?? 'Unknown error';
      if (code == 429 || code == '429') {
        throw RateLimitException(_provider, details: msg);
      }
      throw ApiException(
        'Music model error: ${_short(msg)}',
        details: json.toString(),
      );
    }
  }

  /// Collects base64 audio from the known and likely locations.
  void _collect(
    Map<String, dynamic> json,
    List<String> deltaChunks,
    List<String> finalChunks,
    StringBuffer textOut,
    void Function(String format) onFormat,
  ) {
    final choices = json['choices'];
    if (choices is! List) return;
    for (final c in choices) {
      if (c is! Map) continue;
      final delta = c['delta'];
      if (delta is Map) {
        if (delta['content'] is String) textOut.write(delta['content']);
        _findAudio(delta, deltaChunks, onFormat);
      }
      final message = c['message'];
      if (message is Map) {
        if (message['content'] is String) textOut.write(message['content']);
        _findAudio(message, finalChunks, onFormat);
      }
    }
  }

  void _findAudio(
    Object? node,
    List<String> out,
    void Function(String) onFormat, {
    bool insideAudio = false,
  }) {
    if (node is Map) {
      for (final entry in node.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        final isAudioKey =
            key == 'audio' ||
            key == 'audios' ||
            key == 'audio_url' ||
            key == 'input_audio' ||
            key == 'output_audio';
        if ((insideAudio || isAudioKey) && key == 'format' && value is String) {
          onFormat(value);
        }
        if (insideAudio &&
            key == 'data' &&
            value is String &&
            value.isNotEmpty) {
          out.add(value);
        } else if (value is String && value.startsWith('data:audio')) {
          final semi = value.indexOf(';');
          if (semi > 11) onFormat(value.substring(11, semi));
          final comma = value.indexOf(',');
          if (comma > 0) out.add(value.substring(comma + 1));
        } else {
          _findAudio(
            value,
            out,
            onFormat,
            insideAudio: insideAudio || isAudioKey,
          );
        }
      }
    } else if (node is List) {
      for (final v in node) {
        _findAudio(v, out, onFormat, insideAudio: insideAudio);
      }
    }
  }

  Uint8List _decodeChunks(List<String> chunks) {
    final builder = BytesBuilder(copy: false);
    for (final c in chunks) {
      builder.add(base64.decode(base64.normalize(c.trim())));
    }
    return builder.takeBytes();
  }

  /// Returns (bytes, description, extension). Raw PCM16 gets a WAV header.
  (Uint8List, String, String) _sniff(Uint8List b, String? declared) {
    bool startsWith(List<int> sig) =>
        b.length >= sig.length &&
        Iterable<int>.generate(sig.length).every((i) => b[i] == sig[i]);
    if (startsWith([0x49, 0x44, 0x33]) ||
        (b.length > 1 && b[0] == 0xFF && (b[1] & 0xE0) == 0xE0)) {
      return (b, 'mp3', 'mp3');
    }
    if (startsWith([0x52, 0x49, 0x46, 0x46])) return (b, 'wav', 'wav');
    if (startsWith([0x66, 0x4C, 0x61, 0x43])) return (b, 'flac', 'flac');
    if (startsWith([0x4F, 0x67, 0x67, 0x53])) return (b, 'ogg', 'ogg');
    // Lyria outputs 48 kHz stereo; raw PCM16 is wrapped as WAV.
    return (
      _wavFromPcm16(b, sampleRate: 48000, channels: 2),
      'raw pcm16 (declared ${declared ?? '-'}) → wav',
      'wav',
    );
  }

  Uint8List _wavFromPcm16(
    Uint8List pcm, {
    required int sampleRate,
    required int channels,
  }) {
    final header = ByteData(44);
    final byteRate = sampleRate * channels * 2;
    void str(int off, String s) {
      for (var i = 0; i < s.length; i++) {
        header.setUint8(off + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    header.setUint32(4, 36 + pcm.length, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, channels * 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    str(36, 'data');
    header.setUint32(40, pcm.length, Endian.little);
    return (BytesBuilder()
          ..add(header.buffer.asUint8List())
          ..add(pcm))
        .takeBytes();
  }

  static String _short(String s) =>
      s.length <= 200 ? s : '${s.substring(0, 200)}…';
}
