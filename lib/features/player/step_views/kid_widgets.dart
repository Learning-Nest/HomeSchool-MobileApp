import 'package:flutter/material.dart';
import 'package:homeschooling/features/player/step_views/step_picture.dart';
import 'package:homeschooling/models/images.dart';
import 'package:homeschooling/models/steps.dart';
import 'package:homeschooling/theme/kid_motion.dart';
import 'package:homeschooling/theme/kid_palette.dart';

/// Makes everything inside readable on the light "paper" cards used in child mode. The dark themes (Space) have
/// light default text, which is invisible on paper, so text and icons here get the dark palette colour.
/// Wrap any content that sits on [KidPalette.paper] in this.
class OnPaper extends StatelessWidget {
  const OnPaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Color ink = KidPalette.of(context).tileText;
    final ThemeData theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(bodyColor: ink, displayColor: ink),
        iconTheme: theme.iconTheme.copyWith(color: ink),
      ),
      child: DefaultTextStyle.merge(style: TextStyle(color: ink), child: child),
    );
  }
}

/// The question or instruction at the top of an exercise: big, bold and left-aligned. An optional [image] sits
/// right under the words.
class KidPrompt extends StatelessWidget {
  const KidPrompt(this.text, {super.key, this.image});

  final String text;
  final ImageRef? image;

  @override
  Widget build(BuildContext context) {
    final Text words = Text(
      text,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
    );
    final ImageRef? pic = image;
    if (pic == null || (!pic.usable && pic.alt.trim().isEmpty)) return words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        words,
        const SizedBox(height: 12),
        Center(child: pic.usable ? Alive(kind: AliveKind.float, amount: 0.5, child: StepPicture(image: pic)) : PictureMissingCard(alt: pic.alt)),
      ],
    );
  }
}

/// A small line of help under the prompt.
class KidHint extends StatelessWidget {
  const KidHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600));
  }
}

/// Border of an answer that is not picked.
const Color kTileBorder = Color(0xFFD5D3E8);

/// One big answer button used by single choice and multiple choice. White until picked, then filled with the
/// theme's accent colour with a thick border and a tick. [multi] shows a checkbox on the left instead of the
/// A/B/C badge.
class KidChoiceButton extends StatelessWidget {
  const KidChoiceButton({
    super.key,
    required this.label,
    required this.index,
    required this.selected,
    required this.onTap,
    this.multi = false,
    this.image,
  });

  final String label;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  final bool multi;

  /// A small picture shown between the badge and the words. The words always stay.
  final ImageRef? image;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final Widget leading = multi
        ? Icon(selected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, size: 32, color: p.tileText)
        : CircleAvatar(
            radius: 18,
            backgroundColor: selected ? Colors.white : kTileBorder,
            child: Text(
              String.fromCharCode(65 + (index % 26)),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
            ),
          );
    return SelectPop(
      selected: selected,
      child: OutlinedButton(
      onPressed: () {
        kidTapFeedback();
        onTap();
      },
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(68),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        backgroundColor: selected ? p.accent : p.glass(context),
        foregroundColor: p.tileText,
        side: BorderSide(color: selected ? p.tileText : kTileBorder, width: selected ? 5 : 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      child: Row(
        children: <Widget>[
          leading,
          const SizedBox(width: 12),
          if (image?.usable == true) ...<Widget>[
            SizedBox(
              width: 96,
              child: StepPicture(image: image, maxHeight: 84, radius: 12, showAltWhenMissing: false),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
            ),
          ),
          if (selected && !multi) Icon(Icons.check_circle_rounded, size: 32, color: p.tileText),
        ],
      ),
    ));
  }
}

/// The answers of a choice step. When every option has a picture they are shown as large cards, two to a row;
/// otherwise as a list of [KidChoiceButton]s.
class KidChoiceOptions extends StatelessWidget {
  const KidChoiceOptions({
    super.key,
    required this.options,
    required this.isSelected,
    required this.onTap,
    this.multi = false,
  });

  final List<Choice> options;
  final bool Function(String id) isSelected;
  final ValueChanged<String> onTap;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final bool pictures = options.isNotEmpty && options.every((Choice c) => c.image?.usable == true);
    if (!pictures) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: KidChoiceButton(
                label: options[i].label,
                image: options[i].image,
                index: i,
                multi: multi,
                selected: isSelected(options[i].id),
                onTap: () => onTap(options[i].id),
              ),
            ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            for (final Choice c in options)
              SizedBox(
                width: width,
                child: _KidPictureCard(choice: c, selected: isSelected(c.id), onTap: () => onTap(c.id)),
              ),
          ],
        );
      },
    );
  }
}

/// A picture answer. The picture comes from the server and is shown whole: never cropped or recoloured.
class _KidPictureCard extends StatelessWidget {
  const _KidPictureCard({required this.choice, required this.selected, required this.onTap});

  final Choice choice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final KidPalette p = KidPalette.of(context);
    final String alt = choice.image?.alt.trim() ?? '';
    return SelectPop(
      selected: selected,
      child: Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: alt.isEmpty || alt == choice.label ? choice.label : '${choice.label}. $alt',
      onTap: onTap,
      child: OutlinedButton(
        onPressed: () {
          kidTapFeedback();
          onTap();
        },
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(176),
          padding: const EdgeInsets.all(8),
          backgroundColor: selected ? p.accent : p.glass(context),
          foregroundColor: p.tileText,
          side: BorderSide(color: selected ? p.tileText : kTileBorder, width: selected ? 5 : 3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: 120,
              child: Center(
                child: Alive(kind: AliveKind.float, amount: 0.4, phase: (choice.id.hashCode.abs() % 100) / 100, child: StepPicture(image: choice.image, maxHeight: 120, radius: 12, showAltWhenMissing: false)),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    choice.label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: p.tileText, fontWeight: FontWeight.w800),
                  ),
                ),
                if (selected) ...<Widget>[
                  const SizedBox(width: 4),
                  Icon(Icons.check_circle_rounded, size: 24, color: p.tileText),
                ],
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
