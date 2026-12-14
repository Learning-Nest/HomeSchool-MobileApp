import 'package:flutter/material.dart';

/// One selectable look for the app. To add a theme, add an entry to [kThemeOptions]; the picker, the saved
/// choice and the child screens all read this list, so nothing else needs to change.
class ThemeOption {
  const ThemeOption({
    required this.id,
    required this.name,
    required this.emoji,
    required this.seed,
    required this.dark,
    required this.backdropTop,
    required this.backdropBottom,
    required this.scatter,
    required this.tiles,
    required this.accent,
    required this.strong,
    required this.mascot,
    required this.cheer,
  });

  /// Stable key saved on the device. Never rename an id once it has shipped.
  final String id;

  /// Shown in the picker.
  final String name;
  final String emoji;

  /// Seed for the Material colour scheme.
  final Color seed;

  /// True when the child screens use a dark scheme (light text on a dark backdrop).
  final bool dark;

  /// Top and bottom colours of the child-screen backdrop.
  final Color backdropTop;
  final Color backdropBottom;

  /// Emoji sprinkled faintly over the child-screen backdrop.
  final List<String> scatter;

  /// Bright colours for answer tiles, cards and progress segments, cycled in order.
  final List<Color> tiles;

  /// Main button and selected-answer fill. Dark text must be readable on it.
  final Color accent;

  /// Progress bar fill: stands out against this theme's backdrop.
  final Color strong;

  /// Character shown on the progress bar and finish screen.
  final String mascot;

  /// Cheer shown on the finish screen.
  final String cheer;
}

const ThemeOption kSpaceTheme = ThemeOption(
  id: 'space',
  name: 'Space adventure',
  emoji: '🚀',
  seed: Color(0xFF6C5CE7),
  dark: true,
  backdropTop: Color(0xFF0B1033),
  backdropBottom: Color(0xFF2A1B6B),
  scatter: <String>['⭐', '🪐', '🚀', '🌙', '✨', '☄️'],
  tiles: <Color>[Color(0xFFFFC857), Color(0xFFFF7AA2), Color(0xFF4DD0E1), Color(0xFF9CCC65), Color(0xFFFF8A50)],
  accent: Color(0xFFFFC857),
  strong: Color(0xFFFFC857),
  mascot: '🚀',
  cheer: 'Blast off! Great work!',
);

const ThemeOption kJungleTheme = ThemeOption(
  id: 'jungle',
  name: 'Jungle friends',
  emoji: '🦁',
  seed: Color(0xFF2E9E5B),
  dark: false,
  backdropTop: Color(0xFFEFFAD9),
  backdropBottom: Color(0xFFB9E5A1),
  scatter: <String>['🌿', '🦜', '🐒', '🍃', '🦋', '🌴'],
  tiles: <Color>[Color(0xFFFFD54F), Color(0xFFFF8A65), Color(0xFF4DB6AC), Color(0xFFAED581), Color(0xFFBA68C8)],
  accent: Color(0xFFFFD54F),
  strong: Color(0xFF1F6B38),
  mascot: '🦁',
  cheer: 'Roar! Great work!',
);

const ThemeOption kCandyTheme = ThemeOption(
  id: 'candy',
  name: 'Candy rainbow',
  emoji: '🌈',
  seed: Color(0xFFE91E8C),
  dark: false,
  backdropTop: Color(0xFFFFF0F8),
  backdropBottom: Color(0xFFDDEBFF),
  scatter: <String>['🍭', '🌈', '🍬', '🧁', '🎈', '🦄'],
  tiles: <Color>[Color(0xFFFF80AB), Color(0xFF82B1FF), Color(0xFFFFD180), Color(0xFFB388FF), Color(0xFF80E5C4)],
  accent: Color(0xFFFF80AB),
  strong: Color(0xFFB0155F),
  mascot: '🦄',
  cheer: 'Sweet! Great work!',
);

const ThemeOption kOceanTheme = ThemeOption(
  id: 'ocean',
  name: 'Ocean friends',
  emoji: '🐠',
  seed: Color(0xFF00869E),
  dark: true,
  backdropTop: Color(0xFF032238),
  backdropBottom: Color(0xFF0A4A6E),
  scatter: <String>['🐠', '🐙', '🐚', '🫧', '🐳', '🦀'],
  tiles: <Color>[Color(0xFF5FE0E8), Color(0xFFFFD54F), Color(0xFFFF8A80), Color(0xFFA5D6A7), Color(0xFFB39DDB)],
  accent: Color(0xFF5FE0E8),
  strong: Color(0xFF5FE0E8),
  mascot: '🐠',
  cheer: 'Splash! Great work!',
);

const ThemeOption kDinosaurTheme = ThemeOption(
  id: 'dinosaur',
  name: 'Dinosaur land',
  emoji: '🦕',
  seed: Color(0xFF2F6B3A),
  dark: false,
  backdropTop: Color(0xFFFFF6DE),
  backdropBottom: Color(0xFFF4D9A4),
  scatter: <String>['🦕', '🌋', '🥚', '🌿', '🦖', '🦴'],
  tiles: <Color>[Color(0xFFFFB74D), Color(0xFFAED581), Color(0xFFFF8A65), Color(0xFF4DB6AC), Color(0xFFFFD54F)],
  accent: Color(0xFFFFB74D),
  strong: Color(0xFF2F6B3A),
  mascot: '🦕',
  cheer: 'Stomp! Great work!',
);

const ThemeOption kFarmTheme = ThemeOption(
  id: 'farm',
  name: 'Farm day',
  emoji: '🐮',
  seed: Color(0xFFA5381A),
  dark: false,
  backdropTop: Color(0xFFE3F4FF),
  backdropBottom: Color(0xFFCDEBB0),
  scatter: <String>['🐮', '🐔', '🌻', '🚜', '🐷', '🌽'],
  tiles: <Color>[Color(0xFFFF9E7A), Color(0xFFFFD54F), Color(0xFF81D4FA), Color(0xFFAED581), Color(0xFFF48FB1)],
  accent: Color(0xFFFF9E7A),
  strong: Color(0xFFA5381A),
  mascot: '🐮',
  cheer: 'Yee-haw! Great work!',
);

/// Every theme the picker offers, in display order. Add new themes here.
const List<ThemeOption> kThemeOptions = <ThemeOption>[
  kSpaceTheme,
  kJungleTheme,
  kCandyTheme,
  kOceanTheme,
  kDinosaurTheme,
  kFarmTheme,
];

/// Theme used on child screens until a child picks one.
const String kDefaultChildThemeId = 'space';

/// Theme used on parent screens until a parent picks one.
const String kDefaultParentThemeId = 'jungle';

/// The option with [id], or the first option when [id] is null or no longer exists (for example after a
/// theme was removed in an update).
ThemeOption themeById(String? id) {
  for (final ThemeOption o in kThemeOptions) {
    if (o.id == id) return o;
  }
  return kThemeOptions.first;
}
