import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BeeTheme {
  const BeeTheme({
    required this.id,
    required this.name,
    required this.emoji,
    required this.wallpaperEmoji,
    required this.primary,
    required this.primarySoft,
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.softBorder,
  });

  final String id;
  final String name;
  final String emoji;
  final String wallpaperEmoji;
  final Color primary;
  final Color primarySoft;
  final Color bg;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color softBorder;

  /// Generate a dark-mode variant of this theme by darkening BG/surface and
  /// flipping ink. Primary accent stays for brand consistency.
  BeeTheme toDark() {
    return BeeTheme(
      id: id,
      name: name,
      emoji: emoji,
      wallpaperEmoji: wallpaperEmoji,
      primary: primary,
      primarySoft: Color.alphaBlend(
        primary.withValues(alpha: 0.18),
        const Color(0xFF1F1A14),
      ),
      bg: const Color(0xFF1A1612),
      surface: const Color(0xFF2B2620),
      ink: const Color(0xFFF5EFE6),
      muted: const Color(0xFFA89B8E),
      softBorder: const Color(0xFF3A332B),
    );
  }
}

const _baseInk = Color(0xFF3D2E1F);
const _baseMuted = Color(0xFF8B7B6B);
const _white = Color(0xFFFFFFFF);

const beeThemes = <BeeTheme>[
  BeeTheme(
    id: 'honey',
    name: 'Honey',
    emoji: '🍯',
    wallpaperEmoji: '🐝',
    primary: Color(0xFFFFB84D),
    primarySoft: Color(0xFFFFE5B0),
    bg: Color(0xFFFFF8E7),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFE0D6C4),
  ),
  BeeTheme(
    id: 'sage',
    name: 'Sage',
    emoji: '🌿',
    wallpaperEmoji: '🌿',
    primary: Color(0xFF8FB996),
    primarySoft: Color(0xFFD8E8D9),
    bg: Color(0xFFEDF4E8),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFD0DEC4),
  ),
  BeeTheme(
    id: 'lavender',
    name: 'Lavender',
    emoji: '💜',
    wallpaperEmoji: '🌸',
    primary: Color(0xFFB8A9D9),
    primarySoft: Color(0xFFE5DCF2),
    bg: Color(0xFFF1EBF8),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFD8CCEC),
  ),
  BeeTheme(
    id: 'coral',
    name: 'Coral',
    emoji: '🪸',
    wallpaperEmoji: '🌺',
    primary: Color(0xFFE89B8C),
    primarySoft: Color(0xFFF7D8D0),
    bg: Color(0xFFFAEBE3),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFE8C8BD),
  ),
  BeeTheme(
    id: 'sky',
    name: 'Sky',
    emoji: '🌤️',
    wallpaperEmoji: '☁️',
    primary: Color(0xFF8FC0DA),
    primarySoft: Color(0xFFD4E5F0),
    bg: Color(0xFFE8F2F8),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFC8DCE8),
  ),
  BeeTheme(
    id: 'rose',
    name: 'Rose',
    emoji: '🌹',
    wallpaperEmoji: '🌹',
    primary: Color(0xFFE8A4B8),
    primarySoft: Color(0xFFF6D5DE),
    bg: Color(0xFFFAEAEF),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFE8C4CE),
  ),
  BeeTheme(
    id: 'mint',
    name: 'Mint',
    emoji: '🌱',
    wallpaperEmoji: '🍃',
    primary: Color(0xFF8AD0BA),
    primarySoft: Color(0xFFD2EBE0),
    bg: Color(0xFFE5F4ED),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFC2DED1),
  ),
  BeeTheme(
    id: 'peach',
    name: 'Peach',
    emoji: '🍑',
    wallpaperEmoji: '🍑',
    primary: Color(0xFFFFA88C),
    primarySoft: Color(0xFFFAD8C8),
    bg: Color(0xFFFCEAE0),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFEFCABA),
  ),
  BeeTheme(
    id: 'ocean',
    name: 'Ocean',
    emoji: '🌊',
    wallpaperEmoji: '🌊',
    primary: Color(0xFF6FB8B0),
    primarySoft: Color(0xFFC8E2DE),
    bg: Color(0xFFE5F1EE),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFC0D8D3),
  ),
  BeeTheme(
    id: 'twilight',
    name: 'Twilight',
    emoji: '🌌',
    wallpaperEmoji: '✨',
    primary: Color(0xFFA395CC),
    primarySoft: Color(0xFFDFD7EC),
    bg: Color(0xFFEDE8F4),
    surface: _white,
    ink: _baseInk,
    muted: _baseMuted,
    softBorder: Color(0xFFD0C7E2),
  ),
];

class BeeThemeNotifier extends Notifier<BeeTheme> {
  static const _key = 'bee_theme_id_v1';

  @override
  BeeTheme build() => beeThemes.first;

  Future<void> setById(String id) async {
    final next = beeThemes.firstWhere(
      (t) => t.id == id,
      orElse: () => beeThemes.first,
    );
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
  }

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_key);
    if (id == null) return;
    final next = beeThemes.firstWhere(
      (t) => t.id == id,
      orElse: () => beeThemes.first,
    );
    state = next;
  }
}

final beeThemeProvider =
    NotifierProvider<BeeThemeNotifier, BeeTheme>(BeeThemeNotifier.new);

class BrightnessNotifier extends Notifier<Brightness> {
  static const _key = 'bee_brightness_v1';

  @override
  Brightness build() => Brightness.light;

  Future<void> toggle() async {
    state = state == Brightness.light ? Brightness.dark : Brightness.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, state == Brightness.light ? 'light' : 'dark');
  }

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_key);
    if (v == 'dark') state = Brightness.dark;
  }
}

final brightnessProvider =
    NotifierProvider<BrightnessNotifier, Brightness>(BrightnessNotifier.new);

/// Returns the BeeTheme rendered in the user's chosen brightness.
final activeBeeThemeProvider = Provider<BeeTheme>((ref) {
  final base = ref.watch(beeThemeProvider);
  final brightness = ref.watch(brightnessProvider);
  return brightness == Brightness.dark ? base.toDark() : base;
});

ThemeData buildAppThemeData(BeeTheme t, Brightness brightness) {
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: t.primary,
      brightness: brightness,
      surface: t.bg,
      primary: t.primary,
      onPrimary: t.ink,
    ),
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      foregroundColor: t.ink,
      elevation: 0,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.primary,
      foregroundColor: t.ink,
    ),
  );
}

/// Tiled emoji wallpaper at low opacity. Drop behind your Scaffold body.
class EmojiWallpaper extends StatelessWidget {
  const EmojiWallpaper({
    super.key,
    required this.emoji,
    this.opacity = 0.07,
    this.size = 28.0,
    this.spacing = 18.0,
  });

  final String emoji;
  final double opacity;
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols =
              (constraints.maxWidth / (size + spacing)).ceil() + 1;
          final rows =
              (constraints.maxHeight / (size + spacing)).ceil() + 1;
          return Opacity(
            opacity: opacity,
            child: Wrap(
              children: List.generate(rows * cols, (i) {
                final isOddRow = (i ~/ cols).isOdd;
                return Container(
                  width: (size + spacing),
                  height: (size + spacing),
                  alignment: isOddRow
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Text(
                    emoji,
                    style: TextStyle(fontSize: size),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }
}
