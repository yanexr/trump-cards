import 'package:flutter/material.dart';

/// Where the name of a card is placed.
enum Header { below, above, overlay, banner }

/// How the attribute rows are drawn.
enum Rows { box, line, split }

LinearGradient _vertical(List<Color> colors) =>
    LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors);

LinearGradient _diagonal(List<Color> colors) =>
    LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors);

DecorationImage _texture(String name) => DecorationImage(image: AssetImage('assets/images/$name'), fit: BoxFit.cover);

/// The look of a card. All sizes refer to a card that is 250 wide and 400 high.
class CardStyle {
  const CardStyle({
    required this.id,
    required this.border,
    required this.ink,
    required this.label,
    required this.value,
    required this.accent,
    this.borderImage,
    this.frame = 12,
    this.radius = 26,
    this.face,
    this.faceImage,
    this.faceRadius = 16,
    this.padding = 10,
    this.header = Header.below,
    this.rows = Rows.box,
    Color? muted,
    this.row,
    this.rowAlt,
    this.rowGradient,
    this.valueBox,
    this.band,
    this.bandInk = Colors.white,
    this.font,
    this.valueFont,
    this.titleSize = 19,
    this.textScale = 1,
    this.upper = false,
    this.centered = false,
    this.rowRadius = 9,
    this.imageRadius = 10,
    this.imageBorder,
    this.slanted = false,
    this.shadow = true,
    Color? hint,
  }) : muted = muted ?? label,
       hint = hint ?? accent;

  final String id;
  final Gradient border;
  final DecorationImage? borderImage;
  final double frame;
  final double radius;
  final Gradient? face;
  final DecorationImage? faceImage;
  final double faceRadius;
  final double padding;
  final Header header;
  final Rows rows;
  final Color ink;
  final Color muted;
  final Color label;
  final Color value;
  final Color accent;
  final Color? row;
  final Color? rowAlt;
  final Gradient? rowGradient;
  final Color? valueBox;
  final Color? band;
  final Color bandInk;
  final String? font;
  final String? valueFont;
  final double titleSize;
  final double textScale;
  final bool upper;
  final bool centered;
  final double rowRadius;
  final double imageRadius;
  final Color? imageBorder;
  final bool slanted;
  final bool shadow;
  final Color hint;

  BoxDecoration get outer => BoxDecoration(
    gradient: borderImage == null ? border : null,
    image: borderImage,
    borderRadius: BorderRadius.circular(radius),
  );

  BoxDecoration get inner =>
      BoxDecoration(gradient: face, image: faceImage, borderRadius: BorderRadius.circular(faceRadius));

  String text(String s) => upper ? s.toUpperCase() : s;

  TextStyle title([double scale = 1]) => TextStyle(
    fontFamily: font,
    fontSize: titleSize * scale,
    fontWeight: FontWeight.w800,
    color: band != null && header == Header.above ? bandInk : ink,
    height: 1.1,
  );

  TextStyle body(double size, Color color, {FontWeight weight = FontWeight.w600}) =>
      TextStyle(fontFamily: font, fontSize: size * textScale, color: color, fontWeight: weight, height: 1.25);

  static Gradient _solid(Color c) => LinearGradient(colors: [c, c]);

  static const ids = [
    'classic',
    'caution',
    'colorful',
    'cosmic',
    'handwritten',
    'minimal',
    'neon',
    'ocean',
    'royal',
    'terminal',
    'comic',
    'safari',
    'vintage',
    'maritime',
    'sunshine',
    'berry',
    'quartet',
    'stadium',
    'holo',
  ];

  static CardStyle of(int index, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (ids[index.clamp(0, ids.length - 1)]) {
      case 'caution':
        return CardStyle(
          id: 'caution',
          border: _solid(Colors.black),
          borderImage: _texture('black-yellow.png'),
          frame: 11,
          face: _solid(Colors.black),
          ink: const Color(0xFFFFF200),
          muted: const Color(0xFFD8D800),
          label: Colors.black,
          value: Colors.black,
          row: const Color(0xFFFFF200),
          accent: const Color(0xFFFFF200),
          hint: Colors.black,
          font: 'BlackOpsOne',
          titleSize: 18,
          textScale: 0.95,
        );
      case 'colorful':
        return CardStyle(
          id: 'colorful',
          border: _solid(const Color(0xFFE6A8E0)),
          borderImage: _texture('colored.jpg'),
          radius: 36,
          frame: 11,
          faceRadius: 26,
          face: _solid(const Color(0x3CFFFFFF)),
          ink: const Color(0xFFA358AA),
          muted: const Color(0xFF753F7A),
          label: const Color(0xFFA358AA),
          value: const Color(0xFF8A3E91),
          row: const Color(0x80FFFFFF),
          rowRadius: 16,
          imageRadius: 18,
          accent: const Color(0xFFA358AA),
          font: 'Bangers',
          titleSize: 24,
          textScale: 1.12,
          shadow: false,
        );
      case 'cosmic':
        return CardStyle(
          id: 'cosmic',
          border: _solid(const Color(0xFF1B1446)),
          borderImage: _texture('galaxy.jpg'),
          frame: 11,
          face: _solid(const Color(0x500078A7)),
          ink: const Color(0xFFFFEB3B),
          label: const Color(0xFFFFEB3B),
          value: const Color(0xFFFFEB3B),
          row: const Color(0x80A7007D),
          accent: const Color(0xFFFFEB3B),
          font: 'Audiowide',
          titleSize: 17,
          textScale: 0.92,
        );
      case 'handwritten':
        return CardStyle(
          id: 'handwritten',
          border: _solid(const Color(0xFFF4EEDC)),
          borderImage: _texture('paper.webp'),
          radius: 4,
          frame: 14,
          faceRadius: 0,
          ink: const Color(0xFF002387),
          label: const Color(0xFF002387),
          value: const Color(0xFF002387),
          accent: const Color(0xFF002387),
          hint: const Color(0xFFD2343B),
          font: 'HomemadeApple',
          titleSize: 16,
          textScale: 0.86,
          imageRadius: 2,
          shadow: false,
        );
      case 'minimal':
        return CardStyle(
          id: 'minimal',
          border: _solid(Colors.white),
          radius: 0,
          face: _solid(const Color(0xFFE9E9E9)),
          faceRadius: 0,
          ink: Colors.black,
          muted: const Color(0xFF3A3A3A),
          label: Colors.black,
          value: Colors.black,
          row: Colors.white,
          rowRadius: 0,
          imageRadius: 0,
          accent: Colors.black,
          font: 'RobotoMono',
          titleSize: 17,
          textScale: 0.9,
        );
      case 'neon':
        return CardStyle(
          id: 'neon',
          border: _vertical(const [Color(0xFF270245), Color(0xFF871A85)]),
          radius: 0,
          face: _vertical(const [Color(0xFFFE18D3), Color(0xFFFF2941)]),
          faceRadius: 0,
          ink: const Color(0xFFFEFF38),
          muted: const Color(0xFF270245),
          label: const Color(0xFFFEFF38),
          value: const Color(0xFFFEFF38),
          rowGradient: const LinearGradient(colors: [Color(0xFF270245), Color(0xFF871A85)]),
          accent: const Color(0xFFFEFF38),
          font: 'Bangers',
          titleSize: 24,
          textScale: 1.15,
          rowRadius: 0,
          imageRadius: 0,
          slanted: true,
        );
      case 'ocean':
        return CardStyle(
          id: 'ocean',
          border: _vertical(const [Color(0xFF2196F3), Color(0xFF4CAF50)]),
          frame: 10,
          face: _solid(const Color(0x3CFFFFFF)),
          ink: const Color(0xFF222C30),
          muted: const Color(0xFF3C4E55),
          label: Colors.white,
          value: Colors.white,
          row: const Color(0x6C2195F3),
          accent: const Color(0xFF0D47A1),
          hint: Colors.white,
          font: 'Bangers',
          titleSize: 24,
          textScale: 1.15,
        );
      case 'royal':
        return CardStyle(
          id: 'royal',
          border: _diagonal(const [Color(0xFFC9A227), Color(0xFF8E6A00), Color(0xFFC9A227)]),
          frame: 10,
          face: _solid(const Color(0xFF002369)),
          ink: const Color(0xFFD9AE2C),
          label: const Color(0xFFD9AE2C),
          value: const Color(0xFFE9C352),
          row: const Color(0xFF001B50),
          accent: const Color(0xFFD9AE2C),
          font: 'Meddon',
          valueFont: 'Cinzel',
          titleSize: 15,
          textScale: 0.82,
          centered: true,
        );
      case 'terminal':
        return CardStyle(
          id: 'terminal',
          border: _solid(Colors.black),
          radius: 7,
          frame: 8,
          face: _solid(Colors.black),
          faceRadius: 4,
          ink: const Color(0xFF00FF00),
          muted: const Color(0xFF009C00),
          label: const Color(0xFF00FF00),
          value: const Color(0xFF00FF00),
          accent: const Color(0xFF00C800),
          rows: Rows.line,
          font: 'RobotoMono',
          titleSize: 17,
          textScale: 0.9,
          imageRadius: 3,
          imageBorder: const Color(0xFF00A000),
        );
      case 'comic':
        return CardStyle(
          id: 'comic',
          border: _solid(const Color(0xFFE9D3A4)),
          frame: 14,
          radius: 24,
          ink: Colors.black,
          muted: const Color(0xFF5A4A2A),
          label: Colors.black,
          value: const Color(0xFFD8231B),
          row: const Color(0xFFFFE01A),
          valueBox: const Color(0xFFFFE01A),
          band: const Color(0xFFFFE01A),
          bandInk: Colors.black,
          accent: const Color(0xFFD8231B),
          header: Header.banner,
          rows: Rows.split,
          font: 'Bangers',
          titleSize: 25,
          textScale: 1.15,
          rowRadius: 2,
          imageRadius: 3,
          imageBorder: Colors.black,
        );
      case 'safari':
        return CardStyle(
          id: 'safari',
          border: _diagonal(const [Color(0xFFE2B33C), Color(0xFFB8860B), Color(0xFFE2B33C)]),
          face: _vertical(const [Color(0xFF3B3B3B), Color(0xFF1F1F1F)]),
          ink: const Color(0xFFF6C343),
          muted: const Color(0xFFE8E2D0),
          label: const Color(0xFFF6C343),
          value: Colors.white,
          rowGradient: const LinearGradient(colors: [Color(0xCC6B5320), Color(0x116B5320)]),
          accent: const Color(0xFFF6C343),
          header: Header.above,
          font: 'BebasNeue',
          titleSize: 30,
          textScale: 1.25,
          imageRadius: 14,
        );
      case 'vintage':
        return CardStyle(
          id: 'vintage',
          border: const RadialGradient(radius: 1.1, colors: [Color(0xFFEBD7A8), Color(0xFFC79A5B), Color(0xFF7A5228)]),
          frame: 9,
          radius: 12,
          ink: const Color(0xFF8B1A1A),
          muted: const Color(0xFF4A3018),
          label: const Color(0xFFF4E4C4),
          value: const Color(0xFFF4E4C4),
          row: const Color(0xFF6E1414),
          rowAlt: const Color(0xFF8C2020),
          accent: const Color(0xFF8B1A1A),
          hint: const Color(0xFFF2C46B),
          header: Header.above,
          font: 'Cinzel',
          titleSize: 17,
          textScale: 0.86,
          centered: true,
          rowRadius: 2,
          imageRadius: 2,
          imageBorder: const Color(0xFF3A2410),
        );
      case 'maritime':
        return CardStyle(
          id: 'maritime',
          border: _solid(const Color(0xFF12304F)),
          frame: 10,
          radius: 22,
          face: _vertical(const [Color(0xFFD9E8F4), Color(0xFFBFD5E8)]),
          faceRadius: 12,
          ink: const Color(0xFF12304F),
          muted: const Color(0xFF3D5A78),
          label: const Color(0xFF12304F),
          value: const Color(0xFF12304F),
          row: Colors.white,
          band: const Color(0xFF12304F),
          accent: const Color(0xFF12304F),
          hint: const Color(0xFF3B8ED0),
          header: Header.above,
          font: 'BebasNeue',
          titleSize: 26,
          textScale: 1.22,
          upper: true,
          rowRadius: 3,
          imageRadius: 3,
        );
      case 'sunshine':
        return CardStyle(
          id: 'sunshine',
          border: _solid(const Color(0xFFFFD21F)),
          frame: 17,
          radius: 28,
          face: _solid(Colors.white),
          ink: const Color(0xFF3F9AD0),
          muted: const Color(0xFF3F9AD0),
          label: const Color(0xFF2F5F80),
          value: const Color(0xFF2F5F80),
          accent: const Color(0xFFFFC400),
          hint: const Color(0xFF3F9AD0),
          header: Header.above,
          rows: Rows.line,
          font: 'Bangers',
          titleSize: 26,
          textScale: 1.2,
          upper: true,
          imageRadius: 4,
        );
      case 'berry':
        return CardStyle(
          id: 'berry',
          border: _solid(Colors.white),
          frame: 9,
          radius: 20,
          face: _diagonal(const [Color(0xFFD93E63), Color(0xFFE8606A), Color(0xFFF29A62)]),
          faceRadius: 13,
          ink: Colors.white,
          muted: Colors.white,
          label: Colors.white,
          value: Colors.white,
          row: const Color(0xE6A0144E),
          band: const Color(0xFFA0144E),
          accent: const Color(0xFFA0144E),
          hint: const Color(0xFFFFC38A),
          header: Header.above,
          rowRadius: 7,
          imageRadius: 6,
        );
      case 'quartet':
        return CardStyle(
          id: 'quartet',
          border: _solid(Colors.white),
          frame: 9,
          radius: 18,
          face: _solid(Colors.white),
          ink: const Color(0xFF1E1E1E),
          muted: const Color(0xFF4A4A4A),
          label: const Color(0xFF1E1E1E),
          value: const Color(0xFF1E1E1E),
          band: const Color(0xFF2AA6A4),
          accent: const Color(0xFF2AA6A4),
          header: Header.above,
          rows: Rows.line,
          upper: true,
          titleSize: 17,
          imageRadius: 0,
          shadow: true,
        );
      case 'stadium':
        return CardStyle(
          id: 'stadium',
          border: _diagonal(const [Color(0xFF3557B7), Color(0xFF1E3A8A)]),
          frame: 8,
          radius: 26,
          face: _solid(const Color(0xFFEAF0FA)),
          faceRadius: 19,
          padding: 0,
          ink: Colors.white,
          muted: const Color(0xFF1D2B55),
          label: const Color(0xFF1D2B55),
          value: const Color(0xFF1D2B55),
          row: const Color(0xFFDCE5F5),
          rowAlt: const Color(0xFFC6D3EC),
          band: const Color(0xFF3557B7),
          accent: const Color(0xFF3557B7),
          header: Header.overlay,
          rowRadius: 0,
          imageRadius: 0,
          upper: true,
        );
      case 'holo':
        return CardStyle(
          id: 'holo',
          border: _diagonal(const [
            Color(0xFFFF6EC7),
            Color(0xFF7C5CFF),
            Color(0xFF38BDF8),
            Color(0xFF34D399),
            Color(0xFFFFD166),
          ]),
          frame: 10,
          face: _solid(Colors.white),
          ink: const Color(0xFF1B1530),
          muted: const Color(0xFF6B6485),
          label: const Color(0xFF3A3350),
          value: const Color(0xFF1B1530),
          row: const Color(0xFFF2EEFF),
          accent: const Color(0xFF7C5CFF),
        );
      default:
        return CardStyle(
          id: 'classic',
          border: _solid(dark ? const Color(0xFF242B3F) : Colors.white),
          frame: 11,
          radius: 30,
          face: _solid(dark ? const Color(0xFF141927) : const Color(0xFFECEFF5)),
          faceRadius: 20,
          ink: dark ? const Color(0xFFF1F3F9) : const Color(0xFF141A2E),
          muted: dark ? const Color(0xFFA2AAC2) : const Color(0xFF5E6782),
          label: dark ? const Color(0xFFC5CBDC) : const Color(0xFF3D4660),
          value: dark ? Colors.white : const Color(0xFF141A2E),
          row: dark ? const Color(0xFF242B3F) : Colors.white,
          accent: const Color(0xFF2F6BFF),
          font: 'Nunito',
          titleSize: 20,
          rowRadius: 11,
          imageRadius: 12,
        );
    }
  }
}
