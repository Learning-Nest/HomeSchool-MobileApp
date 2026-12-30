import 'package:flutter/material.dart';
import 'package:homeschooling/models/answer_check.dart';
import 'package:homeschooling/strings.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// What the child sees after pressing Check. It never shows a score or a percentage.
class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({super.key, required this.status, this.answer = ''});

  /// [CheckStatus.right], [CheckStatus.wrong] or [CheckStatus.revealed].
  final CheckStatus status;

  /// The right answer in words, used once every try has been used.
  final String answer;

  @override
  Widget build(BuildContext context) {
    if (status == CheckStatus.open) return const SizedBox.shrink();
    final KidPalette p = KidPalette.of(context);
    final (IconData icon, Color colour, String words) = switch (status) {
      CheckStatus.right => (Icons.check_circle_rounded, const Color(0xFF1B7F3A), Str.checkRight),
      CheckStatus.wrong => (Icons.cancel_rounded, const Color(0xFFB3261E), Str.checkWrong),
      _ => (Icons.lightbulb_rounded, const Color(0xFF8A5A00), '${Str.checkRevealed}\n$answer'),
    };
    return FeedbackPop(
      wrong: status == CheckStatus.wrong,
      child: Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey<String>('answer-feedback'),
        width: double.infinity,
        constraints: const BoxConstraints(maxHeight: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colour, width: 3),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: colour, size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Text(words, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: p.tileText, fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}
