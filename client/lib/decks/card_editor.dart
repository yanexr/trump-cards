import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../cards/playing_card.dart';
import '../core/images.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/wiki.dart';
import '../theme.dart';
import '../ui.dart';

String _plain(double value) {
  if (value != 0 && (value.abs() < 1e-4 || value.abs() >= 1e15)) return value.toString();
  final text = value.toStringAsFixed(6);
  return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
}

double? _parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

class CardEditorScreen extends StatefulWidget {
  const CardEditorScreen({super.key, this.card});

  final GameCard? card;

  @override
  State<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends State<CardEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.card?.name);
  late final TextEditingController _subtitle = TextEditingController(text: widget.card?.subtitle);
  late final TextEditingController _url = TextEditingController(
    text: _isLink(widget.card?.image ?? '') ? widget.card!.image : '',
  );
  late final TextEditingController _credit = TextEditingController(text: widget.card?.imageAttribution);
  late final TextEditingController _license = TextEditingController(text: widget.card?.imageLicense);
  late final List<TextEditingController> _values;
  late final List<String> _initialValues;

  final _scroll = ScrollController();
  late String _image = widget.card?.image ?? '';
  final _unsaved = <String>[];
  String? _autoFor;
  bool _busy = false;
  bool _saved = false;

  static bool _isLink(String path) => path.startsWith('http');

  @override
  void initState() {
    super.initState();
    final settings = context.read<Settings>();
    final deck = context.read<Library>().deck;
    _initialValues = [
      for (var i = 0; i < deck.attributes.length; i++)
        widget.card == null ? '' : _plain(settings.unit(deck.attributes[i].measure).fromBase(widget.card!.values[i])),
    ];
    _values = [for (final v in _initialValues) TextEditingController(text: v)];
    for (final c in [_name, _subtitle, ..._values]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    if (!_saved) {
      for (final path in _unsaved) {
        LocalImages.delete(path);
      }
    }
    for (final c in [_name, _subtitle, _url, _credit, _license, ..._values]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _guarded(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) context.message('cardEditor.imageFailed'.tr(), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  void _useImage(String path, {String credit = '', String license = ''}) {
    if (_unsaved.contains(_image)) {
      LocalImages.delete(_image);
      _unsaved.remove(_image);
    }
    setState(() {
      _image = path;
      _url.text = _isLink(path) ? path : '';
      _credit.text = credit;
      _license.text = license;
    });
  }

  Future<void> _pickPhoto() => _guarded(() async {
    final path = await LocalImages.pick();
    if (path != null) {
      _unsaved.add(path);
      _useImage(path);
    }
  });

  Future<void> _auto() => _guarded(() async {
    final title = _name.text.trim();
    final found = await findImage(title);
    _autoFor = title;
    if (found == null) {
      if (mounted) context.message('cardEditor.noImage'.tr());
      return;
    }
    _useImage(found.url, credit: 'via Wikimedia Commons', license: found.page);
  });

  GameCard _draft(Deck deck, Settings settings) {
    final old = widget.card;
    return GameCard(
      id: old?.id ?? deck.nextCardId(),
      name: _name.text.trim(),
      subtitle: _subtitle.text.trim(),
      image: _image,
      imageAttribution: _credit.text.trim(),
      imageLicense: _license.text.trim(),
      values: [
        for (var i = 0; i < deck.attributes.length; i++)
          _values[i].text == _initialValues[i] && old != null
              ? old.values[i]
              : settings.unit(deck.attributes[i].measure).toBase(_parse(_values[i].text) ?? 0),
      ],
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final library = context.read<Library>();
    final old = widget.card;
    await library.saveCard(_draft(library.deck, context.read<Settings>()));
    _saved = true;
    if (old != null && old.image != _image) await LocalImages.delete(old.image);
    if (mounted) Navigator.pop(context);
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'common.required'.tr() : null;

  String? _number(String? value) {
    if (value == null || value.trim().isEmpty) return 'common.required'.tr();
    return _parse(value) == null ? 'cardEditor.invalidNumber'.tr() : null;
  }

  @override
  Widget build(BuildContext context) {
    final deck = context.watch<Library>().deck;
    final settings = context.watch<Settings>();
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final title = _name.text.trim();
    final canAuto = title.isNotEmpty && title != _autoFor && !_busy;

    final form = Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: _busy ? null : _pickPhoto,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CardImage(
                      _image,
                      fallback: ColoredBox(
                        color: context.colors.surfaceContainerLow,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const IconBadge(icon: Icons.add_photo_alternate_rounded, color: purple, size: 64),
                            const SizedBox(height: 12),
                            Text('cardEditor.addImage'.tr(), style: context.text.titleSmall),
                          ],
                        ),
                      ),
                    ),
                    if (_busy)
                      const ColoredBox(
                        color: Colors.black38,
                        child: Center(child: CircularProgressIndicator(color: Colors.white)),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _pickPhoto,
                icon: const Icon(Icons.photo_library_rounded),
                label: Text('cardEditor.photo'.tr()),
              ),
              Tooltip(
                message: 'cardEditor.autoHint'.tr(),
                child: FilledButton.tonalIcon(
                  onPressed: canAuto ? _auto : null,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text('cardEditor.auto'.tr()),
                ),
              ),
              if (_image.isNotEmpty)
                TextButton.icon(
                  onPressed: _busy ? null : () => _useImage(''),
                  icon: const Icon(Icons.close_rounded),
                  label: Text('cardEditor.removeImage'.tr()),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _url,
            keyboardType: TextInputType.url,
            validator: (v) => v == null || v.isEmpty || v.startsWith('http') ? null : 'common.invalidUrl'.tr(),
            decoration: InputDecoration(
              labelText: 'cardEditor.imageUrl'.tr(),
              prefixIcon: const Icon(Icons.link_rounded),
            ),
            onChanged: (v) => setState(() => _image = v.startsWith('http') ? v : (_isLink(_image) ? '' : _image)),
          ),
          if (_image.isNotEmpty) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _credit,
              decoration: InputDecoration(
                labelText: 'cardEditor.credit'.tr(),
                prefixIcon: const Icon(Icons.copyright_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _license,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'cardEditor.license'.tr(),
                prefixIcon: const Icon(Icons.gavel_rounded),
              ),
            ),
          ],
          SectionTitle('cardEditor.details'.tr()),
          TextFormField(
            controller: _name,
            maxLength: 40,
            validator: _required,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: 'cardEditor.name'.tr(), counterText: ''),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _subtitle,
            maxLength: 40,
            decoration: InputDecoration(labelText: 'cardEditor.subtitle'.tr(), counterText: ''),
          ),
          SectionTitle('cardEditor.values'.tr()),
          for (var i = 0; i < deck.attributes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                controller: _values[i],
                validator: _number,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: InputDecoration(
                  labelText: labelText(deck.attributes[i].label),
                  suffixText: settings.unit(deck.attributes[i].measure).symbol,
                  prefixIcon: Tooltip(
                    message: deck.attributes[i].higherIsBetter
                        ? 'cardEditor.higherWins'.tr()
                        : 'cardEditor.lowerWins'.tr(),
                    child: Icon(
                      deck.attributes[i].higherIsBetter ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                      color: deck.attributes[i].higherIsBetter ? winColor : drawColor,
                    ),
                  ),
                  helperText: deck.attributes[i].higherIsBetter
                      ? 'cardEditor.higherWins'.tr()
                      : 'cardEditor.lowerWins'.tr(),
                ),
              ),
            ),
          const SizedBox(height: 16),
          BigButton(
            label: 'common.save'.tr(),
            icon: Icons.check_rounded,
            color: green,
            height: 64,
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.card == null ? 'cardEditor.newTitle'.tr() : 'cardEditor.editTitle'.tr()),
        actions: [
          TextButton(onPressed: _busy ? null : _save, child: Text('common.save'.tr())),
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Listener(
              onPointerSignal: (event) {
                if (event is! PointerScrollEvent || !_scroll.hasClients) return;
                GestureBinding.instance.pointerSignalResolver.register(event, (_) {
                  final position = _scroll.position;
                  _scroll.jumpTo((position.pixels + event.scrollDelta.dy).clamp(0, position.maxScrollExtent));
                });
              },
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(32, 16, 16, 32),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 400),
                              child: PlayingCard(card: _draft(deck, settings), deck: deck, showInfo: false),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 8, 32, 48),
                          children: [form],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ListView(padding: pagePadding(context), children: [form]),
    );
  }
}
