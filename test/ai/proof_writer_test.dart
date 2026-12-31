import 'dart:convert';

import 'package:discrete_math_solver/ai/claude_client.dart';
import 'package:discrete_math_solver/ai/proof_writer.dart';
import 'package:discrete_math_solver/logic/parser.dart';
import 'package:discrete_math_solver/logic/proof.dart';
import 'package:discrete_math_solver/logic/proof_search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'claude_client_test.dart' show fakeClaude, json;

/// Claude's reply giving [steps] as (line, rule, from).
http.Response proofReply(List<(String, String, List<int>)> steps) => json({
  'stop_reason': 'end_turn',
  'content': [
    {
      'type': 'text',
      'text': jsonEncode({
        'steps': [
          for (final (line, rule, from) in steps)
            {'line': line, 'rule': rule, 'from': from},
        ],
      }),
    },
  ],
});

void main() {
  final premises = [
    for (final p in ['p -> q', 'p', 'p']) parseProposition(p),
  ];
  final conclusion = parseProposition('q');
  Future<Proof> write() =>
      writeProof(ClaudeClient('key'), premises, conclusion);

  test(
    'gives the same proof as the search would, marked as Claude\'s',
    () async {
      late Map<String, dynamic> sent;
      fakeClaude((request) async {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return proofReply([
          ('q', 'Modus ponens', [1, 2]),
          ('q ∨ p', 'Addition', [3]), // past the conclusion, so dropped
        ]);
      });
      final proof = await write();
      expect('$proof', '${findProof(premises, conclusion)}');
      expect(proof.byClaude, isTrue);
      expect(checkProof(proof, premises, conclusion), isTrue);

      expect(sent['messages'][0]['content'], contains('2. p\n'));
      expect(sent['messages'][0]['content'], contains('Conclusion: q'));
      expect(sent['system'], contains('- Modus ponens: p → q,  p  ∴  q'));
      expect(sent['output_config']['format']['type'], 'json_schema');
    },
  );

  test('a wrong step is kept: only the form is checked', () async {
    fakeClaude(
      (_) async => proofReply([
        ('q', 'Simplification', [2]),
      ]),
    );
    expect(checkProof(await write(), premises, conclusion), isFalse);
  });

  test('answers that are not a proof of the conclusion are refused', () async {
    for (final (reply, message) in [
      (proofReply([]), "couldn't find"),
      (
        proofReply([
          ('p ∨ q', 'Addition', [2]),
        ]),
        "didn't reach",
      ),
      (
        proofReply([
          ('q', 'Modus ponens', [1, 7]),
        ]),
        "don't exist",
      ),
      (proofReply([('q', 'Modus ponens', [])]), "don't exist"),
      (
        proofReply([
          ('q &', 'Modus ponens', [1, 2]),
        ]),
        'readable',
      ),
      (
        json({
          'stop_reason': 'end_turn',
          'content': [
            {'type': 'text', 'text': 'Sure! First...'},
          ],
        }),
        'readable',
      ),
    ]) {
      fakeClaude((_) async => reply);
      await expectLater(
        write(),
        throwsA(
          isA<ClaudeException>().having(
            (e) => e.message,
            'message',
            contains(message),
          ),
        ),
      );
    }
  });
}
