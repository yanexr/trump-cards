import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/images.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/wiki.dart';
import '../theme.dart';
import '../ui.dart';
import 'card_style.dart';

const cardWidth = 250.0;
const cardHeight = 400.0;
const cardAspect = cardWidth / cardHeight;

CardStyle currentCardStyle(BuildContext context) =>
    CardStyle.of(context.watch<Settings>().cardDesign, Theme.of(context).brightness);

void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Turns between two faces around the vertical axis.
class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.showBack,
    this.duration = const Duration(milliseconds: 500),
  });

  final Widget front;
  final Widget back;
  final bool showBack;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: showBack ? 1 : 0),
    duration: duration,
    curve: Curves.easeInOutCubic,
    builder: (context, t, _) => turned(t, front, back),
  );
}

Widget turned(double t, Widget front, Widget back) {
  if (t == 0) return front;
  if (t == 1) return back;
  return Transform(
    alignment: Alignment.center,
    transform: Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateY(t * pi),
    child: t > 0.5 ? Transform(alignment: Alignment.center, transform: Matrix4.rotationY(pi), child: back) : front,
  );
}

/// Lays a card out at its design size and scales it to the available space.
class ScaledCard extends StatelessWidget {
  const ScaledCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: cardAspect,
    child: FittedBox(
      child: SizedBox(width: cardWidth, height: cardHeight, child: child),
    ),
  );
}

class CardFrame extends StatelessWidget {
  const CardFrame({super.key, required this.style, required this.child, this.shadow = true, this.padding});

  final CardStyle style;
  final Widget child;
  final bool shadow;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: style.outer.copyWith(
      boxShadow: shadow && style.shadow
          ? const [BoxShadow(color: Color(0x40000000), blurRadius: 18, spreadRadius: -4, offset: Offset(0, 8))]
          : null,
    ),
    child: Padding(
      padding: EdgeInsets.all(style.frame),
      child: DecoratedBox(
        decoration: style.inner,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(style.faceRadius),
          child: Padding(padding: padding ?? EdgeInsets.all(style.padding), child: child),
        ),
      ),
    ),
  );
}

class CardBack extends StatelessWidget {
  const CardBack({super.key, this.style});

  final CardStyle? style;

  @override
  Widget build(BuildContext context) {
    final s = style ?? currentCardStyle(context);
    return ScaledCard(
      child: CardFrame(
        style: s,
        child: CustomPaint(
          painter: _LatticePainter(s.ink.withValues(alpha: 0.14)),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

class _LatticePainter extends CustomPainter {
  _LatticePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    for (var d = -size.height; d < size.width; d += 18) {
      canvas.drawLine(Offset(d, 0), Offset(d + size.height, size.height), paint);
      canvas.drawLine(Offset(d + size.height, 0), Offset(d, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_LatticePainter old) => old.color != color;
}

Future<void> showAttribution(BuildContext context, GameCard card) => showSheet<void>(
  context,
  (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SheetHeader(title: 'card.imageCredit'.tr(), icon: Icons.photo_camera_rounded, color: purple),
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(aspectRatio: 16 / 10, child: CardImage(card.image)),
      ),
      const SizedBox(height: 16),
      Text(card.imageAttribution.isEmpty ? 'card.noCredit'.tr() : card.imageAttribution, style: context.text.bodyLarge),
      if (card.imageLicense.startsWith('http')) ...[
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _open(card.imageLicense),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: Text('card.license'.tr()),
          ),
        ),
      ],
    ],
  ),
);

/// The image of a card, 16:10 like printed cards. Tapping it shows the credit.
class _Picture extends StatelessWidget {
  const _Picture({required this.card, required this.style, this.heroTag, this.credit = true});

  final GameCard card;
  final CardStyle style;
  final Object? heroTag;
  final bool credit;

  @override
  Widget build(BuildContext context) {
    final r = style.imageRadius;
    Widget image = ClipPath(
      clipper: style.slanted ? _SlantedClipper() : null,
      child: ClipRRect(borderRadius: BorderRadius.circular(r), child: CardImage(card.image)),
    );
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);
    if (style.imageBorder != null) {
      image = DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: style.imageBorder!, width: 2),
          borderRadius: BorderRadius.circular(r + 2),
        ),
        child: Padding(padding: const EdgeInsets.all(1), child: image),
      );
    }
    if (!credit) return AspectRatio(aspectRatio: 16 / 10, child: image);
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: () => showAttribution(context, card), child: image),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.card, required this.style, this.onInfo, this.scale = 1});

  final GameCard card;
  final CardStyle style;
  final VoidCallback? onInfo;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final s = style;
    final banded = s.band != null && s.header == Header.above;
    final align = s.centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final info = onInfo == null
        ? null
        : Icon(Icons.info_outline_rounded, size: 19, color: (banded ? s.bandInk : s.muted).withValues(alpha: 0.8));
    Widget content = Row(
      children: [
        if (s.centered && info != null) const SizedBox(width: 19),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: align,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: s.centered ? Alignment.center : AlignmentDirectional.centerStart,
                child: Text(s.text(card.name), maxLines: 1, style: s.title(scale)),
              ),
              if (card.subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  s.text(card.subtitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: s.centered ? TextAlign.center : TextAlign.start,
                  style: s.body(11.5 * scale, banded ? s.bandInk.withValues(alpha: 0.85) : s.muted),
                ),
              ],
            ],
          ),
        ),
        if (info != null) ...[const SizedBox(width: 6), info],
      ],
    );
    if (banded) {
      content = Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
        decoration: BoxDecoration(color: s.band, borderRadius: BorderRadius.circular(s.rowRadius + 2)),
        child: content,
      );
    } else {
      content = Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: content);
    }
    if (onInfo == null) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onInfo, child: content),
    );
  }
}

/// The picture and name of a card, arranged as the style wants.
Widget _top(GameCard card, CardStyle s, {VoidCallback? onInfo, Object? heroTag, bool credit = true}) {
  final picture = _Picture(card: card, style: s, heroTag: heroTag, credit: credit);
  final title = _Title(card: card, style: s, onInfo: onInfo);
  switch (s.header) {
    case Header.below:
      return Column(children: [picture, const SizedBox(height: 8), title]);
    case Header.above:
      return Column(children: [title, const SizedBox(height: 7), picture]);
    case Header.overlay:
      return Stack(
        children: [
          picture,
          PositionedDirectional(
            start: 0,
            end: 40,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Tag(text: s.text(card.name), color: s.band!, style: s.title(0.82)),
                if (card.subtitle.isNotEmpty)
                  _Tag(
                    text: s.text(card.subtitle),
                    color: const Color(0xFFFFD43B),
                    style: s.body(10.5, const Color(0xFF1D2B55), weight: FontWeight.w800),
                  ),
              ],
            ),
          ),
          if (onInfo != null)
            PositionedDirectional(
              top: 6,
              end: 6,
              child: GestureDetector(
                onTap: onInfo,
                child: const CircleAvatar(
                  radius: 13,
                  backgroundColor: Color(0x99000000),
                  child: Icon(Icons.info_outline_rounded, size: 17, color: Colors.white),
                ),
              ),
            ),
        ],
      );
    case Header.banner:
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(padding: const EdgeInsets.only(bottom: 20), child: picture),
          PositionedDirectional(
            start: -2,
            end: 14,
            bottom: 0,
            child: Transform.rotate(
              angle: -0.035,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 4, 8, 3),
                decoration: BoxDecoration(
                  color: s.band,
                  border: Border.all(color: Colors.black, width: 2),
                  boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(3, 3))],
                ),
                child: _Title(card: card, style: s.copyBanner, onInfo: onInfo, scale: 0.95),
              ),
            ),
          ),
        ],
      );
  }
}

extension on CardStyle {
  CardStyle get copyBanner => CardStyle(
    id: id,
    border: border,
    ink: bandInk,
    muted: bandInk,
    label: label,
    value: value,
    accent: accent,
    font: font,
    titleSize: titleSize,
    textScale: textScale,
    upper: true,
  );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color, required this.style});

  final String text;
  final Color color;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Container(
    color: color,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
  );
}

/// A full card. Tapping an attribute calls [onSelect]; tapping the name turns
/// the card around to show a description.
class PlayingCard extends StatefulWidget {
  const PlayingCard({
    super.key,
    required this.card,
    required this.deck,
    this.onSelect,
    this.selected,
    this.selectedColor,
    this.style,
    this.showInfo = true,
    this.heroTag,
  });

  final GameCard card;
  final Deck deck;
  final ValueChanged<int>? onSelect;
  final int? selected;
  final Color? selectedColor;
  final CardStyle? style;
  final bool showInfo;
  final Object? heroTag;

  @override
  State<PlayingCard> createState() => _PlayingCardState();
}

class _PlayingCardState extends State<PlayingCard> {
  bool _info = false;

  @override
  void didUpdateWidget(PlayingCard old) {
    super.didUpdateWidget(old);
    if (old.card.id != widget.card.id) _info = false;
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? currentCardStyle(context);
    final hints = context.watch<Settings>().hints;
    return ScaledCard(
      child: FlipCard(
        showBack: _info,
        front: CardFrame(
          style: style,
          child: Column(
            children: [
              _top(
                widget.card,
                style,
                heroTag: widget.heroTag,
                onInfo: widget.showInfo ? () => setState(() => _info = true) : null,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _Attributes(
                  card: widget.card,
                  deck: widget.deck,
                  style: style,
                  hints: hints,
                  selected: widget.selected,
                  selectedColor: widget.selectedColor ?? style.accent,
                  onSelect: widget.onSelect,
                ),
              ),
            ],
          ),
        ),
        back: _InfoFace(card: widget.card, style: style, onBack: () => setState(() => _info = false)),
      ),
    );
  }
}

class _Attributes extends StatelessWidget {
  const _Attributes({
    required this.card,
    required this.deck,
    required this.style,
    required this.hints,
    required this.selected,
    required this.selectedColor,
    required this.onSelect,
  });

  final GameCard card;
  final Deck deck;
  final CardStyle style;
  final bool hints;
  final int? selected;
  final Color selectedColor;
  final ValueChanged<int>? onSelect;

  static const gap = 5.0;

  Widget _cell(BuildContext context, int i, {required bool grid}) {
    final attribute = deck.attributes[i];
    final (number, unit) = context.value(card.values[i], attribute.measure);
    return _AttributeRow(
      style: style,
      index: i,
      label: labelText(attribute.label),
      number: number,
      unit: unit,
      grid: grid,
      selectedColor: selected == i ? selectedColor : null,
      strength: hints ? deck.strength(i, card.values[i]) : null,
      onTap: onSelect == null ? null : () => onSelect!(i),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = deck.attributes.length;
    if (count == 0) return const SizedBox.shrink();
    if (count == 6 || count == 8) {
      return Padding(
        padding: style.padding == 0 ? const EdgeInsets.fromLTRB(8, 0, 8, 8) : EdgeInsets.zero,
        child: Column(
          children: [
            for (var r = 0; r < count ~/ 2; r++) ...[
              if (r > 0) const SizedBox(height: gap),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _cell(context, 2 * r, grid: true)),
                    const SizedBox(width: gap),
                    Expanded(child: _cell(context, 2 * r + 1, grid: true)),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, size) {
        final fit = (size.maxHeight - gap * (count - 1)) / count;
        final height = fit < 22 ? 26.0 : min(fit, 46.0);
        final rows = [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: gap),
            SizedBox(height: height, child: _cell(context, i, grid: false)),
          ],
        ];
        return fit < 22 ? ListView(padding: EdgeInsets.zero, children: rows) : Column(children: rows);
      },
    );
  }
}

class _AttributeRow extends StatelessWidget {
  const _AttributeRow({
    required this.style,
    required this.index,
    required this.label,
    required this.number,
    required this.unit,
    required this.grid,
    required this.selectedColor,
    required this.strength,
    required this.onTap,
  });

  final CardStyle style;
  final int index;
  final String label;
  final String number;
  final String unit;
  final bool grid;
  final Color? selectedColor;
  final double? strength;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = style;
    final selected = selectedColor != null;
    final labelColor = selected ? Colors.white : s.label;
    final valueColor = selected ? Colors.white : s.value;
    final fill = s.rowAlt != null && index.isOdd ? s.rowAlt : s.row;

    final labelWidget = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: grid && s.centered ? Alignment.center : AlignmentDirectional.centerStart,
      child: Text(s.text(label), maxLines: 1, style: s.body(grid ? 10.5 : 11.5, labelColor, weight: FontWeight.w700)),
    );
    final valueWidget = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: grid && s.centered ? Alignment.center : AlignmentDirectional.centerEnd,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: number,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            if (unit.isNotEmpty)
              TextSpan(
                text: ' $unit',
                style: TextStyle(fontSize: (grid ? 10 : 9.5) * s.textScale, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        maxLines: 1,
        style: TextStyle(
          fontFamily: s.valueFont ?? s.font,
          fontSize: (grid ? 17 : 14) * s.textScale,
          color: valueColor,
          height: 1.15,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    final radius = BorderRadius.circular(s.rowRadius);
    BoxDecoration box(Color? color, [Gradient? gradient]) => BoxDecoration(
      color: selected ? selectedColor : color,
      gradient: selected ? null : gradient,
      borderRadius: radius,
    );

    Widget content;
    if (s.rows == Rows.split) {
      final labelBox = Container(
        decoration: box(fill, s.rowGradient),
        padding: const EdgeInsets.symmetric(horizontal: 7),
        alignment: AlignmentDirectional.centerStart,
        child: labelWidget,
      );
      final valueBox = Container(
        decoration: box(s.valueBox ?? fill),
        padding: const EdgeInsets.symmetric(horizontal: 7),
        alignment: grid ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
        child: valueWidget,
      );
      content = grid
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 2, child: labelBox),
                const SizedBox(height: 3),
                Expanded(flex: 3, child: valueBox),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: labelBox),
                const SizedBox(width: 3),
                Expanded(flex: 2, child: valueBox),
              ],
            );
    } else {
      final inner = grid
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: s.centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [labelWidget, const SizedBox(height: 1), valueWidget],
            )
          : Row(
              children: [
                Expanded(child: labelWidget),
                const SizedBox(width: 6),
                Flexible(child: valueWidget),
              ],
            );
      content = AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(horizontal: s.rows == Rows.line && !selected ? 3 : 9),
        decoration: s.rows == Rows.line
            ? BoxDecoration(
                color: selected ? selectedColor : Colors.transparent,
                borderRadius: selected ? BorderRadius.circular(6) : null,
                border: selected ? null : Border(bottom: BorderSide(color: s.muted.withValues(alpha: 0.35))),
              )
            : box(fill, s.rowGradient),
        child: inner,
      );
    }

    if (strength != null && !selected) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          content,
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: FractionallySizedBox(
              widthFactor: strength!.clamp(0.04, 1.0),
              child: Container(
                height: s.rows == Rows.line ? 2.5 : 3,
                margin: s.rows == Rows.line ? EdgeInsets.zero : const EdgeInsets.fromLTRB(4, 0, 4, 2),
                decoration: BoxDecoration(color: s.hint, borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ),
        ],
      );
    }
    if (s.slanted) content = ClipPath(clipper: _SlantedClipper(), child: content);

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '$label: $number $unit',
      excludeSemantics: true,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        scale: selected ? 1.04 : 1,
        child: MouseRegion(
          cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: content),
        ),
      ),
    );
  }
}

class _SlantedClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const slope = 7.0;
    const bend = 4.0;
    return Path()
      ..moveTo(slope, bend / 2)
      ..lineTo(size.width * 0.1, bend)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - slope, size.height)
      ..lineTo(size.width * 0.7, size.height - bend)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_SlantedClipper old) => false;
}

class _InfoFace extends StatefulWidget {
  const _InfoFace({required this.card, required this.style, required this.onBack});

  final GameCard card;
  final CardStyle style;
  final VoidCallback onBack;

  @override
  State<_InfoFace> createState() => _InfoFaceState();
}

class _InfoFaceState extends State<_InfoFace> {
  Future<Article?>? _article;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _article ??= fetchArticle(widget.card.name, Localizations.localeOf(context).languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.style;
    final ink = s.header == Header.overlay ? s.muted : s.ink;
    final body = s.body(
      12,
      s.header == Header.overlay
          ? s.muted
          : s.muted == s.label
          ? ink
          : s.muted,
    );
    final link = s.body(11, ink, weight: FontWeight.w800).copyWith(decoration: TextDecoration.underline);

    return CardFrame(
      style: s,
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                visualDensity: VisualDensity.compact,
                color: ink,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              ),
              Expanded(
                child: Text(
                  s.text(widget.card.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: s.title(0.9).copyWith(color: ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 6),
              child: FutureBuilder<Article?>(
                future: _article,
                builder: (context, snapshot) {
                  final article = snapshot.data;
                  return ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.card.subtitle.isNotEmpty) ...[
                            Text(s.text(widget.card.subtitle), style: body.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                          ],
                          if (snapshot.connectionState != ConnectionState.done)
                            Padding(
                              padding: const EdgeInsets.only(top: 40),
                              child: Center(child: CircularProgressIndicator(color: ink, strokeWidth: 3)),
                            )
                          else if (article == null)
                            Text('card.noDescription'.tr(), style: body)
                          else ...[
                            Text(article.text, style: body),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: () => _open(article.url),
                              child: Text('card.readMore'.tr(), style: link),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () => _open('https://creativecommons.org/licenses/by-sa/4.0/'),
                              child: Text(
                                'card.textLicense'.tr(),
                                style: link.copyWith(fontSize: 9.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card reduced to its picture, name and the attribute that was played.
class DuelFace extends StatelessWidget {
  const DuelFace({super.key, required this.card, required this.deck, required this.attribute, this.color});

  final GameCard card;
  final Deck deck;
  final int attribute;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = currentCardStyle(context);
    final a = deck.attributes[attribute];
    final (number, unit) = context.value(card.values[attribute], a.measure);
    final ink = color == null ? s.value : Colors.white;
    return ScaledCard(
      child: CardFrame(
        style: s,
        child: Column(
          children: [
            _top(card, s, credit: false),
            const SizedBox(height: 10),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                margin: s.padding == 0 ? const EdgeInsets.fromLTRB(8, 0, 8, 8) : EdgeInsets.zero,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: color ?? s.row ?? s.valueBox ?? s.band ?? s.accent.withValues(alpha: 0.18),
                  gradient: color == null ? s.rowGradient : null,
                  borderRadius: BorderRadius.circular(max(s.rowRadius, 6) + 4),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        s.text(labelText(a.label)),
                        style: s.body(14, color == null ? s.label : Colors.white, weight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: number,
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                              if (unit.isNotEmpty)
                                TextSpan(
                                  text: ' $unit',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                            ],
                          ),
                          style: TextStyle(
                            fontFamily: s.valueFont ?? s.font,
                            fontSize: 40 * s.textScale,
                            color: ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
