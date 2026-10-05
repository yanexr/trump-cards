import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../cards/playing_card.dart';
import '../core/images.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';
import 'card_editor.dart';

const byName = -2;
const byYear = -1;

final _year = RegExp(r'\b(1[0-9]{3}|20[0-9]{2})\b');

int? yearOf(GameCard card) => int.tryParse(_year.firstMatch(card.subtitle)?.group(1) ?? '');

bool hasYears(Deck deck) =>
    deck.cards.isNotEmpty && deck.cards.where((c) => yearOf(c) != null).length * 2 >= deck.cards.length;

/// The cards of [deck] by name, year or the value of an attribute, best first.
List<GameCard> sortedCards(Deck deck, int sort) {
  final cards = [...deck.cards];
  switch (sort) {
    case byName:
      cards.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    case byYear:
      cards.sort((a, b) => (yearOf(a) ?? 99999).compareTo(yearOf(b) ?? 99999));
    default:
      final higher = deck.attributes[sort].higherIsBetter;
      cards.sort(
        (a, b) => higher ? b.values[sort].compareTo(a.values[sort]) : a.values[sort].compareTo(b.values[sort]),
      );
  }
  return cards;
}

bool canEdit(Deck deck, GameCard card) => deck.userCreated || card.isUserCreated;

void editCard(BuildContext context, [GameCard? card]) => card == null
    ? Navigator.pushNamed(context, '/card-editor')
    : Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CardEditorScreen(card: card)));

Future<bool> deleteCard(BuildContext context, GameCard card) async {
  final library = context.read<Library>();
  if (!await confirm(
    context,
    title: 'cards.deleteTitle'.tr(),
    message: 'cards.deleteMessage'.tr(args: [card.name]),
    action: 'common.delete'.tr(),
    icon: Icons.delete_rounded,
    destructive: true,
  )) {
    return false;
  }
  await library.deleteCard(card);
  return true;
}

Future<void> cardActions(BuildContext context, GameCard card) async {
  final action = await showSheet<String>(
    context,
    (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(width: 80, height: 50, child: CardImage(card.image, cacheWidth: 240)),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(card.name, style: sheet.text.headlineSmall)),
            ],
          ),
        ),
        Group(
          children: [
            Tile(
              icon: Icons.edit_rounded,
              color: purple,
              title: 'cards.editCard'.tr(),
              onTap: () => Navigator.pop(sheet, 'edit'),
            ),
            Tile(
              icon: Icons.delete_rounded,
              color: loseColor,
              title: 'common.delete'.tr(),
              onTap: () => Navigator.pop(sheet, 'delete'),
            ),
          ],
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (action == 'edit') editCard(context, card);
  if (action == 'delete') await deleteCard(context, card);
}

class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  int _sort = byName;

  @override
  Widget build(BuildContext context) {
    final deck = context.watch<Library>().deck;
    final sort = _sort >= deck.attributes.length || (_sort == byYear && !hasYears(deck)) ? byName : _sort;
    final cards = sortedCards(deck, sort);
    final options = <(int, String, IconData?)>[
      (byName, 'cards.byName'.tr(), Icons.sort_by_alpha_rounded),
      if (hasYears(deck)) (byYear, 'cards.byYear'.tr(), Icons.calendar_month_rounded),
      for (final (i, a) in deck.attributes.indexed)
        (i, labelText(a.label), a.higherIsBetter ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(deckText(deck.name))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => editCard(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('cards.add'.tr()),
      ),
      body: cards.isEmpty
          ? EmptyState(icon: Icons.style_rounded, text: 'cards.empty'.tr())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 56,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: pagePadding(context, maxWidth: 1100).left, vertical: 6),
                      children: [
                        for (final (value, label, icon) in options)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: _Chip(
                              label: label,
                              icon: icon,
                              selected: sort == value,
                              onTap: () => setState(() => _sort = value),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: pagePadding(context, maxWidth: 1100, top: 12, bottom: 100),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.98,
                    ),
                    itemCount: cards.length,
                    itemBuilder: (context, i) => _Tile(
                      card: cards[i],
                      deck: deck,
                      attribute: sort >= 0 ? sort : null,
                      onTap: () => Navigator.of(context).push(
                        PageRouteBuilder<void>(
                          transitionDuration: const Duration(milliseconds: 450),
                          reverseTransitionDuration: const Duration(milliseconds: 350),
                          pageBuilder: (_, _, _) => CardViewer(sort: sort, cardId: cards[i].id),
                          transitionsBuilder: (_, animation, _, child) => FadeTransition(
                            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.colors.surface : context.colors.onSurface;
    return Material(
      color: selected ? context.colors.onSurface : context.colors.surfaceContainerLow,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
              Text(label, style: context.text.labelLarge?.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.card, required this.deck, required this.attribute, required this.onTap});

  final GameCard card;
  final Deck deck;
  final int? attribute;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final editable = canEdit(deck, card);
    final subtitle = attribute == null
        ? card.subtitle
        : () {
            final (number, unit) = context.value(card.values[attribute!], deck.attributes[attribute!].measure);
            return '$number $unit'.trim();
          }();
    return Panel(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: GestureDetector(
        onSecondaryTap: editable ? () => cardActions(context, card) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(tag: 'card-${card.id}', child: CardImage(card.image, cacheWidth: 480)),
                  if (editable)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: IconButton(
                        tooltip: 'library.more'.tr(),
                        onPressed: () => cardActions(context, card),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.4),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(36, 36),
                        ),
                        icon: const Icon(Icons.more_horiz_rounded, size: 20),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(card.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(
                        color: attribute == null ? context.colors.onSurfaceVariant : blue,
                        fontWeight: attribute == null ? null : FontWeight.w900,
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

class CardViewer extends StatefulWidget {
  const CardViewer({super.key, required this.sort, required this.cardId});

  final int sort;
  final int cardId;

  @override
  State<CardViewer> createState() => _CardViewerState();
}

class _CardViewerState extends State<CardViewer> {
  PageController? _controller;
  double _fraction = 0.8;
  int _page = -1;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _fit(Size size, List<GameCard> cards) {
    final cardWidth = (size.height - 40) * cardAspect;
    final fraction = ((cardWidth.clamp(0.0, size.width - 40) + 32) / size.width).clamp(0.2, 1.0);
    if (_controller == null || (fraction - _fraction).abs() > 0.01) {
      _controller?.dispose();
      _fraction = fraction;
      _controller = PageController(viewportFraction: fraction, initialPage: _page);
    }
  }

  void _go(int delta, int count) {
    final target = _page + delta;
    if (target >= 0 && target < count) {
      _controller?.animateToPage(target, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deck = context.watch<Library>().deck;
    final cards = sortedCards(deck, widget.sort);
    if (cards.isEmpty) return const Scaffold();
    if (_page < 0) _page = cards.indexWhere((c) => c.id == widget.cardId).clamp(0, cards.length - 1);
    _page = _page.clamp(0, cards.length - 1);
    final wide = MediaQuery.sizeOf(context).width >= 700;

    Widget arrow(IconData icon, int delta) => IconButton.filledTonal(
      onPressed: _page + delta >= 0 && _page + delta < cards.length ? () => _go(delta, cards.length) : null,
      style: IconButton.styleFrom(backgroundColor: context.colors.surfaceContainerLow, minimumSize: const Size(56, 56)),
      icon: Icon(icon),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1, cards.length),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(1, cards.length),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(title: Text('${_page + 1} / ${cards.length}'), centerTitle: true),
          body: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, size) {
                    _fit(size.biggest, cards);
                    final pages = PageView.builder(
                      controller: _controller,
                      itemCount: cards.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (context, i) => AnimatedBuilder(
                        animation: _controller!,
                        builder: (context, child) {
                          final page = _controller!.hasClients && _controller!.position.haveDimensions
                              ? _controller!.page!
                              : _page.toDouble();
                          final distance = (page - i).abs().clamp(0.0, 1.0);
                          return Opacity(
                            opacity: 1 - distance * 0.4,
                            child: Transform.scale(scale: 1 - distance * 0.1, child: child),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                          child: Center(
                            child: PlayingCard(card: cards[i], deck: deck, heroTag: 'card-${cards[i].id}'),
                          ),
                        ),
                      ),
                    );
                    if (!wide) return pages;
                    return Row(
                      children: [
                        const SizedBox(width: 16),
                        arrow(Icons.chevron_left_rounded, -1),
                        Expanded(child: pages),
                        arrow(Icons.chevron_right_rounded, 1),
                        const SizedBox(width: 16),
                      ],
                    );
                  },
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: _page >= 0 && canEdit(deck, cards[_page])
                    ? Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => editCard(context, cards[_page]),
                              icon: const Icon(Icons.edit_rounded),
                              label: Text('cards.editCard'.tr()),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: loseColor),
                              onPressed: () => deleteCard(context, cards[_page]),
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: Text('common.delete'.tr()),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
