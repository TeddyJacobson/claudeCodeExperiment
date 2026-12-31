import 'dart:convert';

import 'package:discrete_math_solver/ai/claude_client.dart';
import 'package:discrete_math_solver/ai/proof_explainer.dart';
import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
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

/// The user-facing message when Claude's reply is [handler]'s.
Future<String> messageFor(MockClientHandler handler) async {
  fakeClaude(handler);
  try {
    await ClaudeClient('key').ask(system: 's', prompt: 'p');
  } on ClaudeException catch (e) {
    return e.message;
  }
  return fail('no ClaudeException');
}

void main() {
  test('sends the numbered proof and returns only the text', () async {
    late http.Request sent;
    fakeClaude((request) async {
      sent = request;
      return json({
        'stop_reason': 'end_turn',
        'content': [
          {'type': 'thinking', 'thinking': 'hmm'},
          {'type': 'text', 'text': 'Because p → q.\n'},
        ],
      });
    });
    final premises = [parseProposition('p -> q'), parseProposition('p')];
    final conclusion = parseProposition('q');
    final answer = await explainProof(
      ClaudeClient('sk-test'),
      findProof(premises, conclusion)!,
      conclusion,
    );
    expect(answer, 'Because p → q.');

    expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
    expect(sent.headers['x-api-key'], 'sk-test');
    expect(sent.body, isNot(contains('sk-test')));
    final prompt = (jsonDecode(sent.body) as Map)['messages'][0]['content'];
    expect(prompt, contains('Conclusion to prove: q'));
    expect(prompt, contains('1. p → q [Premise]'));
    expect(prompt, contains('3. q [1, 2, Modus ponens]'));
  });

  test('each kind of failure gives a helpful message', () async {
    Future<String> forStatus(int status) => messageFor(
      (_) async => json({
        'error': {'message': 'model not found'},
      }, status),
    );
    expect(await forStatus(401), contains('API key'));
    expect(await forStatus(402), contains('billing'));
    expect(await forStatus(429), contains('limit'));
    expect(await forStatus(529), contains('busy'));
    expect(await forStatus(404), contains('model not found'));
    expect(
      await messageFor((_) async => http.Response('<html>', 502)),
      contains('busy'),
    );
    expect(
      await messageFor((_) async => throw http.ClientException('offline')),
      contains('internet connection'),
    );
  });

  test('a refused, cut-off or empty answer is not shown as one', () async {
    Future<String> forReply(String stopReason, String text) => messageFor(
      (_) async => json({
        'stop_reason': stopReason,
        'content': [
          {'type': 'text', 'text': text},
        ],
      }),
    );
    expect(await forReply('refusal', 'Partial'), contains('declined'));
    expect(await forReply('max_tokens', 'Partial'), contains('cut off'));
    expect(await forReply('end_turn', ''), contains('empty'));
  });
}
