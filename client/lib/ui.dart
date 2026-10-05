import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/store.dart';
import 'theme.dart';

extension AppContext on BuildContext {
  String get numberLocale {
    final language = Localizations.localeOf(this).languageCode;
    return language == 'ar' ? 'en' : language;
  }

  (String, String) value(double base, String measure) => watch<Settings>().format(base, measure, numberLocale);

  TextTheme get text => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get dark => Theme.of(this).brightness == Brightness.dark;

  void message(String text, {bool error = false}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), backgroundColor: error ? colors.error : null));
  }
}

String _slug(String text) => text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

String _translated(String prefix, String text) {
  final key = '$prefix.${_slug(text)}';
  final result = key.tr();
  return result == key ? text : result;
}

String labelText(String label) => _translated('labels', label);
String deckText(String name) => _translated('decks', name);

String playerName(Settings settings) => settings.username.isEmpty ? 'common.player'.tr() : settings.username;

/// Page padding that centres the content of a full-width scroll view.
EdgeInsets pagePadding(BuildContext context, {double maxWidth = 640, double top = 8, double bottom = 48}) {
  final side = max(20.0, (MediaQuery.sizeOf(context).width - maxWidth) / 2);
  return EdgeInsets.fromLTRB(side, top, side, bottom + MediaQuery.paddingOf(context).bottom);
}

Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.86),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context),
    ),
  ),
);

class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.subtitle, this.icon, this.color});

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      children: [
        if (icon != null) ...[IconBadge(icon: icon!, color: color ?? blue, size: 52), const SizedBox(width: 14)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.headlineSmall),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color, this.size = 44, this.solid = false});

  final IconData icon;
  final Color color;
  final double size;
  final bool solid;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: solid ? color : color.withValues(alpha: context.dark ? 0.22 : 0.13),
      borderRadius: BorderRadius.circular(size * 0.34),
    ),
    child: Icon(icon, size: size * 0.5, color: solid ? Colors.white : color),
  );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  IconData icon = Icons.help_outline_rounded,
  bool destructive = false,
}) async {
  final color = destructive ? loseColor : blue;
  final result = await showSheet<bool>(
    context,
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          child: IconBadge(icon: icon, color: color, size: 64),
        ),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: context.text.headlineSmall),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
        ),
        const SizedBox(height: 28),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
        const SizedBox(height: 10),
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text('common.cancel'.tr())),
      ],
    ),
  );
  return result ?? false;
}

/// A flat rounded surface, optionally tappable.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.onTap, this.color});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.colors.surfaceContainerLow,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 28, 6, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant, letterSpacing: 1.2),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Large colourful pill used for the main actions of a screen.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
    this.icon,
    this.subtitle,
    this.height = 76,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color color;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: color,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(icon == null ? 28 : 26, 0, 12, 0),
              child: Row(
                children: [
                  if (icon != null) ...[Icon(icon, color: Colors.white, size: 30), const SizedBox(width: 18)],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    width: height - 24,
                    height: height - 24,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round translucent icon button for use on images.
class GlassButton extends StatelessWidget {
  const GlassButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: context.colors.surfaceContainerLow.withValues(alpha: 0.77),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(width: 52, height: 52, child: Icon(icon, color: context.colors.onSurface)),
      ),
    ),
  );
}

/// A pill shaped segmented control with a sliding thumb.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.label,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final Widget Function(T value, bool selected) label;

  @override
  Widget build(BuildContext context) {
    final index = max(0, values.indexOf(selected));
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(color: context.colors.surfaceContainer, shape: const StadiumBorder()),
      child: LayoutBuilder(
        builder: (context, size) {
          final width = size.maxWidth / values.length;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedPositionedDirectional(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                start: width * index,
                top: 0,
                bottom: 0,
                width: width,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: context.dark ? context.colors.surfaceContainerHighest : Colors.white,
                    shape: const StadiumBorder(),
                    shadows: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: context.dark ? 0.3 : 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final v in values)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: v == selected,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(v),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: DefaultTextStyle.merge(
                                style: context.text.labelLarge?.copyWith(
                                  color: v == selected ? context.colors.onSurface : context.colors.onSurfaceVariant,
                                ),
                                child: IconTheme.merge(
                                  data: IconThemeData(
                                    size: 18,
                                    color: v == selected ? context.colors.onSurface : context.colors.onSurfaceVariant,
                                  ),
                                  child: FittedBox(fit: BoxFit.scaleDown, child: label(v, v == selected)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A row in a settings group: icon, title, optional value and trailing widget.
class Tile extends StatelessWidget {
  const Tile({super.key, required this.title, this.icon, this.subtitle, this.trailing, this.onTap, this.color});

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          if (icon != null) ...[IconBadge(icon: icon!, color: color ?? blue, size: 40), const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w800)),
                if (subtitle != null)
                  Text(subtitle!, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    ),
  );
}

/// Tiles stacked on one panel with dividers between them.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[if (i > 0) const Divider(indent: 18, endIndent: 18), child],
      ],
    ),
  );
}

/// A tile that shows the current choice and opens a sheet to change it.
class SelectTile<T> extends StatelessWidget {
  const SelectTile({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.color,
  });

  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => Tile(
    title: title,
    icon: icon,
    color: color,
    subtitle: options[value],
    trailing: Icon(Icons.unfold_more_rounded, color: context.colors.onSurfaceVariant),
    onTap: () async {
      final choice = await showSheet<T>(
        context,
        (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 12),
              child: Text(title, style: context.text.headlineSmall),
            ),
            for (final e in options.entries)
              ListTile(
                selected: e.key == value,
                selectedTileColor: blue.withValues(alpha: 0.1),
                selectedColor: context.colors.onSurface,
                title: Text(e.value),
                trailing: e.key == value ? const Icon(Icons.check_circle_rounded, color: blue) : null,
                onTap: () => Navigator.pop(context, e.key),
              ),
          ],
        ),
      );
      if (choice != null) onChanged(choice);
    },
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(icon: icon, color: context.colors.onSurfaceVariant, size: 80),
          const SizedBox(height: 20),
          Text(text, textAlign: TextAlign.center, style: context.text.titleMedium),
          if (action != null) ...[const SizedBox(height: 24), action!],
        ],
      ),
    ),
  );
}

class NameField extends StatefulWidget {
  const NameField({super.key});

  @override
  State<NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<NameField> {
  late final TextEditingController _controller = TextEditingController(text: context.read<Settings>().username);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    maxLength: 20,
    textCapitalization: TextCapitalization.words,
    style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w800),
    decoration: InputDecoration(
      labelText: 'common.yourName'.tr(),
      hintText: 'common.player'.tr(),
      prefixIcon: const Icon(Icons.face_rounded),
      counterText: '',
    ),
    onChanged: context.read<Settings>().setUsername,
  );
}
