import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:homeschooling/models/steps.dart';

/// How many times a child can check an answer. After the last miss the right answer is shown and the step is over.
/// The server scores by the try that was right: 100, 80, 60 and 40 %, and nothing once the answer is shown.
const int kMaxTries = 4;

enum CheckStatus {
  /// Not checked yet.
  open,

  /// The last try was right. The step is over.
  right,

  /// The last try was wrong and the child may try again.
  wrong,

  /// Every try was wrong: the right answer is shown. The step is over.
  revealed;

  /// True when the answer can no longer be changed.
  bool get locked => this == CheckStatus.right || this == CheckStatus.revealed;
}

/// Lets the app tell the child right or wrong at once, also offline. The key arrives scrambled (see the backend's
/// `check_blob`) so it cannot be read by looking at the data; the server still does all the scoring.
class AnswerCheck {
  const AnswerCheck._(this.type, this._key);

  /// The step type this key belongs to.
  final String type;
  final Map<String, dynamic> _key;

  /// Null when the step has no check, or one this app cannot read: the step then works without instant feedback.
  static AnswerCheck? tryParse(Object? json, String type) {
    if (json is! Map || json['v'] != 1) return null;
    final Object? salt = json['salt'];
    final Object? data = json['data'];
    if (salt is! String || data is! String) return null;
    try {
      final List<int> scrambled = base64Decode(data);
      final List<int> stream = <int>[];
      for (int block = 0; stream.length < scrambled.length; block++) {
        stream.addAll(sha256.convert(utf8.encode('$salt:$block')).bytes);
      }
      final Object? key = jsonDecode(
        utf8.decode(<int>[for (int i = 0; i < scrambled.length; i++) scrambled[i] ^ stream[i]]),
      );
      if (key is! Map<String, dynamic> || !_usable(type, key)) return null;
      return AnswerCheck._(type, key);
    } on FormatException {
      return null;
    }
  }

  static bool _usable(String type, Map<String, dynamic> key) {
    bool strings(Object? v) => v is List && v.isNotEmpty && v.every((Object? e) => e is String);
    return switch (type) {
      'single_choice' || 'multi_choice' => strings(key['correct']),
      'numeric_input' => key['answer'] is num && (key['tolerance'] == null || key['tolerance'] is num),
      'short_text' => strings(key['accepted']),
      'sequence_order' => strings(key['correct_order']),
      'match_pairs' => key['pairs'] is List &&
          (key['pairs'] as List<Object?>).isNotEmpty &&
          (key['pairs'] as List<Object?>).every((Object? p) => p is List && p.length == 2 && strings(p)),
      _ => false,
    };
  }

  List<String> _list(String field) => (_key[field] as List<Object?>).cast<String>();

  static String _pair(Object? p) => jsonEncode(p);

  Set<String> get _pairs => <String>{for (final Object? p in _key['pairs'] as List<Object?>) _pair(p)};

  /// The same rule the server uses for full marks on this step.
  bool isRight(Object? answer) {
    switch (type) {
      case 'single_choice':
        final List<String> correct = _list('correct');
        return correct.length == 1 && answer == correct.first;
      case 'multi_choice':
        if (answer is! List) return false;
        final Set<Object?> given = answer.toSet();
        final Set<String> correct = _list('correct').toSet();
        return given.length == correct.length && given.containsAll(correct);
      case 'numeric_input':
        final num? given = answer is num ? answer : (answer is String ? num.tryParse(answer.trim()) : null);
        if (given == null) return false;
        return (given - (_key['answer'] as num)).abs() <= ((_key['tolerance'] as num?) ?? 0);
      case 'short_text':
        if (answer is! String) return false;
        final String given = answer.trim().toLowerCase();
        return _list('accepted').any((String a) => a.trim().toLowerCase() == given);
      case 'sequence_order':
        final List<String> order = _list('correct_order');
        if (answer is! List || answer.length != order.length) return false;
        for (int i = 0; i < order.length; i++) {
          if (answer[i] != order[i]) return false;
        }
        return true;
      case 'match_pairs':
        if (answer is! List) return false;
        final Set<String> given = <String>{
          for (final Object? p in answer)
            if (p is List && p.length == 2) _pair(p),
        };
        final Set<String> expected = _pairs;
        return given.length == expected.length && given.containsAll(expected);
      default:
        return false;
    }
  }

  /// True when two answers mean the same, so pressing Check again without changing anything costs no try.
  bool same(Object? a, Object? b) => _canonical(a) == _canonical(b);

  String _canonical(Object? answer) {
    if (answer is List && (type == 'multi_choice' || type == 'match_pairs')) {
      return jsonEncode(<String>[for (final Object? e in answer) jsonEncode(e)]..sort());
    }
    if (type == 'short_text' && answer is String) return answer.trim().toLowerCase();
    if (type == 'numeric_input') {
      final num? n = answer is num ? answer : (answer is String ? num.tryParse(answer.trim()) : null);
      if (n != null) return n.toDouble().toString();
    }
    return jsonEncode(answer);
  }

  CheckStatus statusOf(List<Object?> tries) {
    if (tries.isEmpty) return CheckStatus.open;
    if (isRight(tries.last)) return CheckStatus.right;
    return tries.length >= kMaxTries ? CheckStatus.revealed : CheckStatus.wrong;
  }

  /// The right answer in words, shown after the last miss.
  String describe(ActivityStep step) {
    String label(List<Choice> from, String id) {
      for (int i = 0; i < from.length; i++) {
        if (from[i].id != id) continue;
        return from[i].label.trim().isEmpty ? String.fromCharCode(65 + (i % 26)) : from[i].label;
      }
      return id;
    }

    final List<Choice> options = switch (step) {
      SingleChoiceStep s => s.options,
      MultiChoiceStep s => s.options,
      SequenceOrderStep s => s.items,
      _ => const <Choice>[],
    };
    switch (type) {
      case 'single_choice' || 'multi_choice':
        return _list('correct').map((String id) => label(options, id)).join(', ');
      case 'numeric_input':
        final num n = _key['answer'] as num;
        return n == n.roundToDouble() ? n.round().toString() : n.toString();
      case 'short_text':
        return _list('accepted').first;
      case 'sequence_order':
        return _list('correct_order').map((String id) => label(options, id)).join(' → ');
      case 'match_pairs':
        final List<Choice> left = step is MatchPairsStep ? step.left : const <Choice>[];
        final List<Choice> right = step is MatchPairsStep ? step.right : const <Choice>[];
        return (_key['pairs'] as List<Object?>).map((Object? p) {
          final List<Object?> pair = p as List<Object?>;
          return '${label(left, pair[0] as String)} → ${label(right, pair[1] as String)}';
        }).join('\n');
      default:
        return '';
    }
  }
}

/// The checks of a definition's steps by step id.
Map<String, AnswerCheck> parseAnswerChecks(Object? steps) {
  final Map<String, AnswerCheck> out = <String, AnswerCheck>{};
  if (steps is! List) return out;
  for (final Object? step in steps) {
    if (step is! Map) continue;
    final Object? id = step['id'];
    final Object? type = step['type'];
    if (id is! String || type is! String) continue;
    final AnswerCheck? check = AnswerCheck.tryParse(step['check'], type);
    if (check != null) out[id] = check;
  }
  return out;
}
