import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../cards/card_style.dart';
import '../cards/playing_card.dart';
import '../core/measures.dart';
import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';
import 'about_screen.dart';

const languages = {
  'en': 'English',
  'ar': 'العربية',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'hi': 'हिन्दी',
  'it': 'Italiano',
  'ja': '日本語',
  'ko': '한국어',
  'pt': 'Português',
  'ru': 'Русский',
  'uk': 'Українська',
  'zh': '中文',
};

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _units = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<Settings>();
    return Scaffold(
      appBar: AppBar(title: Text('settings.title'.tr())),
      body: ListView(
        padding: pagePadding(context),
        children: [
          const NameField(),
          SectionTitle('settings.appearance'.tr()),
          Segmented<ThemeMode>(
            values: ThemeMode.values,
            selected: settings.themeMode,
            onChanged: settings.setThemeMode,
            label: (mode, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(switch (mode) {
                  ThemeMode.system => Icons.brightness_auto_rounded,
                  ThemeMode.light => Icons.light_mode_rounded,
                  ThemeMode.dark => Icons.dark_mode_rounded,
                }),
                const SizedBox(width: 6),
                Text('settings.theme${mode.name[0].toUpperCase()}${mode.name.substring(1)}'.tr()),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Group(
            children: [
              SelectTile<String>(
                title: 'settings.language'.tr(),
                icon: Icons.translate_rounded,
                color: purple,
                value: context.locale.languageCode,
                options: languages,
                onChanged: (code) => context.setLocale(Locale(code)),
              ),
            ],
          ),
          SectionTitle('settings.cardDesign'.tr()),
          const _DesignPicker(),
          const SizedBox(height: 12),
          Group(
            children: [
              Tile(
                icon: Icons.signal_cellular_alt_rounded,
                color: green,
                title: 'settings.hints'.tr(),
                subtitle: 'settings.hintsHint'.tr(),
                trailing: Switch(value: settings.hints, onChanged: settings.setHints),
                onTap: () => settings.setHints(!settings.hints),
              ),
            ],
          ),
          SectionTitle('settings.units'.tr()),
          Panel(
            padding: EdgeInsets.zero,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  Tile(
                    icon: Icons.straighten_rounded,
                    color: drawColor,
                    title: 'settings.unitsTitle'.tr(),
                    subtitle: 'settings.unitsHint'.tr(),
                    trailing: AnimatedRotation(
                      turns: _units ? 0.5 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: const Icon(Icons.expand_more_rounded),
                    ),
                    onTap: () => setState(() => _units = !_units),
                  ),
                  if (_units)
                    for (final m in measures.values.where((m) => m.units.length > 1)) ...[
                      const Divider(indent: 18, endIndent: 18),
                      SelectTile<int>(
                        key: ValueKey('${m.key}-${context.locale}'),
                        title: 'measure.${m.key}'.tr(),
                        value: settings.unitIndex(m),
                        options: {
                          for (final (i, u) in m.units.indexed)
                            i: u.symbol.isEmpty ? 'units.${u.name}'.tr() : '${'units.${u.name}'.tr()} (${u.symbol})',
                        },
                        onChanged: (i) => settings.setUnit(m, i),
                      ),
                    ],
                ],
              ),
            ),
          ),
          SectionTitle('settings.about'.tr()),
          const AboutCard(),
        ],
      ),
    );
  }
}

class _DesignPicker extends StatelessWidget {
  const _DesignPicker();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<Settings>();
    final deck = context.watch<Library>().deck;
    final sample = deck.cards.firstOrNull;
    final brightness = Theme.of(context).brightness;
    if (sample == null) return const SizedBox.shrink();
    return SizedBox(
      height: 300,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: CardStyle.ids.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final selected = settings.cardDesign == i;
          return GestureDetector(
            onTap: () => settings.setCardDesign(i),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 250,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: selected ? blue : Colors.transparent, width: 3),
                    ),
                    child: IgnorePointer(
                      child: PlayingCard(card: sample, deck: deck, style: CardStyle.of(i, brightness), showInfo: false),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'design.${CardStyle.ids[i]}'.tr(),
                    style: context.text.labelLarge?.copyWith(color: selected ? blue : null),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
