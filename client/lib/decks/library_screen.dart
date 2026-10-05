import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/images.dart';
import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';
import 'deck_editor.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String? _loading;

  @override
  void initState() {
    super.initState();
    final library = context.read<Library>();
    if (library.remote.isEmpty && !library.remoteLoading) Future.microtask(library.loadRemote);
  }

  Future<void> _select(DeckEntry entry) async {
    final library = context.read<Library>();
    setState(() => _loading = entry.key);
    try {
      await library.select(entry);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) context.message('library.loadFailed'.tr(), error: true);
    }
    if (mounted) setState(() => _loading = null);
  }

  Future<void> _save(String name, String extension, String content) async {
    final path = await FilePicker.saveFile(
      dialogTitle: name,
      fileName: '$name.$extension',
      bytes: utf8.encode(content),
    );
    if (path != null && mounted) context.message('library.saved'.tr());
  }

  Future<void> _actions(DeckEntry entry) async {
    final library = context.read<Library>();
    final user = entry.source == DeckSource.user;
    final action = await showSheet<String>(
      context,
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                CoverImage(image: entry.thumbnail, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(deckText(entry.name), style: context.text.headlineSmall),
                      Text(
                        'library.cards'.tr(args: ['${entry.count}']),
                        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Group(
            children: [
              Tile(
                icon: Icons.check_rounded,
                color: blue,
                title: 'library.use'.tr(),
                onTap: () => Navigator.pop(context, 'use'),
              ),
              if (user)
                Tile(
                  icon: Icons.edit_rounded,
                  color: purple,
                  title: 'common.edit'.tr(),
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
              Tile(
                icon: Icons.data_object_rounded,
                color: green,
                title: 'library.exportJson'.tr(),
                subtitle: 'library.exportJsonHint'.tr(),
                onTap: () => Navigator.pop(context, 'json'),
              ),
              Tile(
                icon: Icons.table_chart_rounded,
                color: green,
                title: 'library.exportCsv'.tr(),
                subtitle: 'library.exportCsvHint'.tr(),
                onTap: () => Navigator.pop(context, 'csv'),
              ),
              if (user)
                Tile(
                  icon: Icons.delete_rounded,
                  color: loseColor,
                  title: 'common.delete'.tr(),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
            ],
          ),
        ],
      ),
    );
    if (action == null || !mounted) return;
    try {
      switch (action) {
        case 'use':
          await _select(entry);
        case 'edit':
          final deck = await library.open(entry);
          if (mounted) {
            await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DeckEditorScreen(deck: deck)));
          }
        case 'json':
          final deck = await library.open(entry);
          await _save(deckText(deck.name), 'json', await library.exportJson(deck));
        case 'csv':
          final deck = await library.open(entry);
          await _save(deckText(deck.name), 'csv', library.exportCsv(deck));
        case 'delete':
          if (await confirm(
            context,
            title: 'library.deleteTitle'.tr(),
            message: 'library.deleteMessage'.tr(args: [entry.name]),
            action: 'common.delete'.tr(),
            icon: Icons.delete_rounded,
            destructive: true,
          )) {
            await library.deleteDeck(entry);
          }
      }
    } catch (_) {
      if (mounted) context.message('library.loadFailed'.tr(), error: true);
    }
  }

  Future<void> _import() async {
    final library = context.read<Library>();
    try {
      final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
      if (file == null) return;
      await library.importDeck(utf8.decode(await file.readAsBytes()));
      if (mounted) {
        context.message('library.imported'.tr());
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) context.message('library.importFailed'.tr(), error: true);
    }
  }

  Future<void> _add() async {
    final choice = await showSheet<String>(
      context,
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(title: 'library.new'.tr(), icon: Icons.add_rounded, color: purple),
          Group(
            children: [
              Tile(
                icon: Icons.auto_awesome_rounded,
                color: purple,
                title: 'library.create'.tr(),
                subtitle: 'library.createHint'.tr(),
                onTap: () => Navigator.pop(context, 'create'),
              ),
              Tile(
                icon: Icons.file_open_rounded,
                color: blue,
                title: 'library.import'.tr(),
                subtitle: 'library.importHint'.tr(),
                onTap: () => Navigator.pop(context, 'import'),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'create') {
      Navigator.pushNamed(context, '/card-deck-editor');
    } else if (choice == 'import') {
      _import();
    }
  }

  Widget _grid(List<DeckEntry> entries, String selected) => SliverGrid.builder(
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 210,
      mainAxisSpacing: 20,
      crossAxisSpacing: 16,
      childAspectRatio: 0.72,
    ),
    itemCount: entries.length,
    itemBuilder: (context, i) => _DeckCard(
      entry: entries[i],
      selected: entries[i].key == selected,
      loading: entries[i].key == _loading,
      onTap: _loading == null ? () => _select(entries[i]) : null,
      onMore: () => _actions(entries[i]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final library = context.watch<Library>();
    Widget title(String text) => SliverToBoxAdapter(child: SectionTitle(text));
    return Scaffold(
      appBar: AppBar(title: Text('library.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_rounded),
        label: Text('library.new'.tr()),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: pagePadding(context, maxWidth: 1100, top: 0, bottom: 100),
            sliver: SliverMainAxisGroup(
              slivers: [
                if (library.user.isNotEmpty) ...[title('library.yours'.tr()), _grid(library.user, library.selectedKey)],
                title('library.builtIn'.tr()),
                _grid(library.bundled, library.selectedKey),
                title('library.online'.tr()),
                if (library.remoteLoading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (library.remoteFailed)
                  SliverToBoxAdapter(
                    child: Panel(
                      padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
                      child: Row(
                        children: [
                          Icon(Icons.cloud_off_rounded, color: context.colors.onSurfaceVariant),
                          const SizedBox(width: 14),
                          Expanded(child: Text('library.offline'.tr())),
                          TextButton(onPressed: library.loadRemote, child: Text('common.retry'.tr())),
                        ],
                      ),
                    ),
                  )
                else
                  _grid(library.remote, library.selectedKey),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A square deck picture.
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.image, required this.size});

  final String image;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 0.24),
    child: SizedBox.square(dimension: size, child: CardImage(image, cacheWidth: 400)),
  );
}

class _DeckCard extends StatelessWidget {
  const _DeckCard({
    required this.entry,
    required this.selected,
    required this.loading,
    required this.onTap,
    required this.onMore,
  });

  final DeckEntry entry;
  final bool selected;
  final bool loading;
  final VoidCallback? onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onMore,
      onSecondaryTap: onMore,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: EdgeInsets.all(selected ? 4 : 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: selected ? blue : Colors.transparent, width: 3),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(selected ? 24 : 30),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CardImage(entry.thumbnail, cacheWidth: 480),
                      if (loading)
                        const ColoredBox(
                          color: Colors.black45,
                          child: Center(child: CircularProgressIndicator(color: Colors.white)),
                        ),
                      if (selected)
                        const Positioned(
                          left: 10,
                          top: 10,
                          child: CircleAvatar(
                            radius: 15,
                            backgroundColor: blue,
                            child: Icon(Icons.check_rounded, size: 19, color: Colors.white),
                          ),
                        ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: IconButton(
                          tooltip: 'library.more'.tr(),
                          onPressed: onMore,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.35),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(38, 38),
                          ),
                          icon: const Icon(Icons.more_horiz_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deckText(entry.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(color: selected ? blue : null),
                  ),
                  Text(
                    'library.cards'.tr(args: ['${entry.count}']),
                    style: context.text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
