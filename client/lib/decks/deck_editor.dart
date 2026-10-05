import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/images.dart';
import '../core/measures.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';
import 'cards_screen.dart';

class _Draft {
  _Draft({String label = '', this.measure = 'count', this.higher = true}) : label = TextEditingController(text: label);

  final TextEditingController label;
  String measure;
  bool higher;
}

String measureTitle(String key) {
  final symbols = measureOf(key).units.map((u) => u.symbol).where((s) => s.isNotEmpty).take(3).join(', ');
  return symbols.isEmpty ? 'measure.$key'.tr() : '${'measure.$key'.tr()} ($symbols)';
}

class DeckEditorScreen extends StatefulWidget {
  const DeckEditorScreen({super.key, this.deck});

  final Deck? deck;

  @override
  State<DeckEditorScreen> createState() => _DeckEditorScreenState();
}

class _DeckEditorScreenState extends State<DeckEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.deck?.name);
  late final TextEditingController _background = TextEditingController(
    text: widget.deck?.background.startsWith('http') ?? false ? widget.deck!.background : '',
  );
  late final List<_Draft> _drafts = widget.deck == null
      ? [_Draft(), _Draft()]
      : [for (final a in widget.deck!.attributes) _Draft(label: a.label, measure: a.measure, higher: a.higherIsBetter)];

  bool get _locked => widget.deck != null && widget.deck!.cards.isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _background.dispose();
    for (final d in _drafts) {
      d.label.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_drafts.isEmpty) {
      context.message('deckEditor.needAttribute'.tr(), error: true);
      return;
    }
    final library = context.read<Library>();
    final navigator = Navigator.of(context);
    final attributes = [
      for (final d in _drafts) Attribute(label: d.label.text.trim(), measure: d.measure, higherIsBetter: d.higher),
    ];
    final existing = widget.deck;
    final background = _background.text.trim().isEmpty && existing != null && !existing.background.startsWith('http')
        ? existing.background
        : _background.text.trim();
    final deck = existing == null
        ? library.newDeck(_name.text.trim(), background, attributes)
        : existing.copyWith(name: _name.text.trim(), background: background, attributes: attributes);
    await library.saveDeck(deck);
    if (existing == null) {
      navigator
        ..popUntil((route) => route.isFirst)
        ..push(MaterialPageRoute<void>(builder: (_) => const CardsScreen()));
    } else {
      navigator.pop();
    }
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'common.required'.tr() : null;

  Future<void> _pickMeasure(_Draft draft) async {
    final key = await showSheet<String>(
      context,
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text('deckEditor.measure'.tr(), style: context.text.headlineSmall),
          ),
          for (final key in measures.keys)
            ListTile(
              selected: key == draft.measure,
              selectedTileColor: blue.withValues(alpha: 0.1),
              selectedColor: context.colors.onSurface,
              title: Text(measureTitle(key)),
              trailing: key == draft.measure ? const Icon(Icons.check_circle_rounded, color: blue) : null,
              onTap: () => Navigator.pop(context, key),
            ),
        ],
      ),
    );
    if (key != null) setState(() => draft.measure = key);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deck == null ? 'deckEditor.newTitle'.tr() : 'deckEditor.editTitle'.tr()),
        actions: [
          TextButton(onPressed: _save, child: Text('common.save'.tr())),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: AspectRatio(
                aspectRatio: 2,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CardImage(
                      _background.text.isNotEmpty ? _background.text : (widget.deck?.background ?? ''),
                      fallback: const DecoratedBox(
                        decoration: BoxDecoration(gradient: LinearGradient(colors: [blue, purple, coral])),
                      ),
                    ),
                    Center(
                      child: Text(
                        _name.text.isEmpty ? 'deckEditor.newTitle'.tr() : _name.text,
                        textAlign: TextAlign.center,
                        style: context.text.headlineMedium?.copyWith(
                          color: Colors.white,
                          shadows: const [Shadow(blurRadius: 12, color: Colors.black54)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              maxLength: 30,
              validator: _required,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: 'deckEditor.name'.tr(), counterText: ''),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _background,
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() {}),
              validator: (v) => v == null || v.isEmpty || v.startsWith('http') ? null : 'common.invalidUrl'.tr(),
              decoration: InputDecoration(
                labelText: 'deckEditor.background'.tr(),
                helperText: 'deckEditor.backgroundHint'.tr(),
                helperMaxLines: 2,
                prefixIcon: const Icon(Icons.wallpaper_rounded),
              ),
            ),
            SectionTitle('deckEditor.attributes'.tr()),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
              child: Text(
                _locked ? 'deckEditor.locked'.tr() : 'deckEditor.attributesHint'.tr(),
                style: context.text.bodyMedium?.copyWith(color: _locked ? drawColor : colors.onSurfaceVariant),
              ),
            ),
            for (var i = 0; i < _drafts.length; i++) _attribute(i),
            if (!_locked)
              OutlinedButton.icon(
                onPressed: () => setState(() => _drafts.add(_Draft())),
                icon: const Icon(Icons.add_rounded),
                label: Text('deckEditor.addAttribute'.tr()),
              ),
            const SizedBox(height: 28),
            BigButton(label: 'common.save'.tr(), icon: Icons.check_rounded, color: green, height: 64, onPressed: _save),
          ],
        ),
      ),
    );
  }

  Widget _attribute(int i) {
    final draft = _drafts[i];
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Panel(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: purple,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: draft.label,
                    maxLength: 24,
                    validator: _required,
                    decoration: InputDecoration(
                      labelText: 'deckEditor.label'.tr(),
                      counterText: '',
                      fillColor: colors.surfaceContainer,
                    ),
                  ),
                ),
                if (!_locked)
                  IconButton(
                    tooltip: 'common.delete'.tr(),
                    onPressed: () => setState(() => _drafts.removeAt(i).label.dispose()),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Material(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Tile(
                icon: Icons.straighten_rounded,
                color: blue,
                title: 'deckEditor.measure'.tr(),
                subtitle: measureTitle(draft.measure),
                trailing: Icon(Icons.unfold_more_rounded, color: colors.onSurfaceVariant),
                onTap: () => _pickMeasure(draft),
              ),
            ),
            const SizedBox(height: 12),
            Segmented<bool>(
              values: const [true, false],
              selected: draft.higher,
              onChanged: (v) => setState(() => draft.higher = v),
              label: (v, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(v ? Icons.trending_up_rounded : Icons.trending_down_rounded),
                  const SizedBox(width: 6),
                  Text(v ? 'deckEditor.higherWins'.tr() : 'deckEditor.lowerWins'.tr()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
