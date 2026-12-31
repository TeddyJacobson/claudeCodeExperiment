/// Stands in for the Claude API in tests, so none of them go online.
library;

import 'dart:convert';

import 'package:discrete_math_solver/ai/claude_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Answers every request with [handler] instead of the network.
void fakeClaude(MockClientHandler handler) {
  final real = ClaudeClient.newHttpClient;
  ClaudeClient.newHttpClient = () => MockClient(handler);
  addTearDown(() => ClaudeClient.newHttpClient = real);
}

/// A response with [body] as JSON.
http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// Claude's reply saying [text].
http.Response textReply(String text, {String stopReason = 'end_turn'}) => json({
  'stop_reason': stopReason,
  'content': [
    {'type': 'text', 'text': text},
  ],
});

/// Claude's reply giving [steps] as (line, rule, from).
http.Response proofReply(List<(String, String, List<int>)> steps) => textReply(
  jsonEncode({
    'steps': [
      for (final (line, rule, from) in steps)
        {'line': line, 'rule': rule, 'from': from},
    ],
  }),
);
