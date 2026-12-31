import '../../logic/proof_search.dart';
import 'saved_item.dart';

/// An argument the user saved in the Direct Proof Solver: its premises,
/// the conclusion to reach from them, and the proof if one was generated.
class SavedArgument extends SavedItem {
  const SavedArgument({
    required super.id,
    required super.name,
    required super.lastEdited,
    this.premises = const [],
    this.conclusion = '',
    this.proof,
    this.explanation,
  });

  /// The text of each premise field, in order.
  final List<String> premises;

  /// The text of the conclusion field.
  final String conclusion;

  /// The proof showing when it was saved, or null if none was.
  final Proof? proof;

  /// Claude's explanation of [proof], or null if there was none.
  final String? explanation;

  /// The same argument without its proof and the proof's explanation.
  SavedArgument withoutProof() => SavedArgument(
    id: id,
    name: name,
    lastEdited: lastEdited,
    premises: premises,
    conclusion: conclusion,
  );

  @override
  Map<String, Object> toJson() => {
    ...baseJson,
    'premises': premises,
    'conclusion': conclusion,
    'proof': ?proof?.toJson(),
    if (proof?.byClaude ?? false) 'proofByClaude': true,
    'explanation': ?explanation,
  };

  /// Reads one entry written by [toJson]; throws [FormatException] (or a
  /// [TypeError]) if the data is not in that shape. Entries saved before
  /// premises existed load with none.
  factory SavedArgument.fromJson(Map<String, dynamic> json) => SavedArgument(
    id: json['id'] as String,
    name: json['name'] as String,
    lastEdited: DateTime.parse(json['lastEdited'] as String),
    premises: [for (final p in json['premises'] as List? ?? []) p as String],
    conclusion: json['conclusion'] as String? ?? '',
    proof: _readProof(json['proof'], byClaude: json['proofByClaude'] == true),
    explanation: switch (json['explanation']) {
      final String text => text,
      _ => null,
    },
  );

  /// The stored proof, or null if there is none or it can't be read: it can
  /// be generated again, so that is no reason to lose the argument.
  static Proof? _readProof(Object? json, {required bool byClaude}) {
    if (json == null) return null;
    try {
      return Proof.fromJson(json as List, byClaude: byClaude);
    } catch (_) {
      return null;
    }
  }
}
