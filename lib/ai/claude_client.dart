import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Something went wrong asking Claude; [message] is ready to show the user.
class ClaudeException implements Exception {
  const ClaudeException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Claude did answer, but not with anything usable (as opposed to not being
/// reached at all).
class UnusableAnswerException extends ClaudeException {
  const UnusableAnswerException(super.message);
}

/// Asks Claude one question at a time over the Claude API, billed to the
/// owner of [_apiKey]. There is no official Dart SDK, so this is plain HTTP.
class ClaudeClient {
  ClaudeClient(this._apiKey);

  static const _model = 'claude-opus-5-6';
  static final _url = Uri.https('api.anthropic.com', '/v1/messages');
  static const _timeout = Duration(minutes: 3);

  /// Makes the connection; tests swap in a fake one.
  @visibleForTesting
  static http.Client Function() newHttpClient = http.Client.new;

  final String _apiKey;
  final http.Client _http = newHttpClient();

  /// Claude's answer to [prompt], following the instructions in [system].
  /// Throws a [ClaudeException] if there is no complete answer.
  ///
  /// [effort] ('low', 'medium', 'high'...) is how hard Claude thinks first:
  /// more is slower and costs more. With a JSON [schema], the answer is JSON
  /// in that shape.
  Future<String> ask({
    required String system,
    required String prompt,
    String effort = 'medium',
    Map<String, Object>? schema,
  }) async {
    final http.Response response;
    try {
      response = await _http
          .post(
            _url,
            headers: {
              'content-type': 'application/json',
              'x-api-key': _apiKey,
              'anthropic-version': '2026-10-21',
              'anthropic-beta': 'server-side-fallback-2026-07-01',
              // Without this the API turns away calls made from a web page.
              if (kIsWeb) 'anthropic-dangerous-direct-browser-access': 'true',
            },
            body: jsonEncode({
              'model': _model,
              'max_tokens': 16000, // includes Claude's thinking
              'output_config': {
                'effort': effort,
                if (schema != null)
                  'format': {'type': 'json_schema', 'schema': schema},
              },
              // If a safety filter wrongly declines, another model answers.
              'fallbacks': 'default',
              'system': system,
              'messages': [
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const ClaudeException('Claude took too long to answer.');
    } on http.ClientException {
      throw const ClaudeException(
        "Couldn't reach Claude. Check your internet connection.",
      );
    }

    final Map<String, dynamic> body;
    try {
      body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ClaudeException(_problem(response.statusCode, null));
    }
    if (response.statusCode != 200) {
      final error = body['error'];
      final detail = error is Map ? error['message'] : null;
      throw ClaudeException(
        _problem(response.statusCode, detail is String ? detail : null),
      );
    }
    return _answerIn(body);
  }

  /// Stops any question still waiting for its answer.
  void close() => _http.close();

  static String _answerIn(Map<String, dynamic> body) {
    switch (body['stop_reason']) {
      case 'refusal':
        throw const UnusableAnswerException('Claude declined to answer this.');
      case 'max_tokens':
        throw const UnusableAnswerException("Claude's answer was cut off.");
    }
    // Other blocks (such as thinking) may come before the text.
    final text = [
      for (final block in body['content'] as List? ?? [])
        if (block case {'type': 'text', 'text': final String text}) text,
    ].join().trim();
    if (text.isEmpty) {
      throw const UnusableAnswerException('Claude sent back an empty answer.');
    }
    return text;
  }

  /// What to tell the user about an HTTP [status] that is not a success;
  /// [detail] is the API's own explanation.
  static String _problem(int status, String? detail) => switch (status) {
    401 => "Claude didn't accept your API key. Check it in Settings.",
    402 =>
      'There is a billing problem with your Claude Console account. '
          'Check that it has credits.',
    429 =>
      'You have reached a usage limit. Try again in a minute, or check the '
          'limits in the Claude Console.',
    >= 500 => 'Claude is busy or having trouble. Try again in a minute.',
    _ => "Claude couldn't answer: ${detail ?? 'error $status'}",
  };
}
