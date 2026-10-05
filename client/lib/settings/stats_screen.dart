import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';
import '../theme.dart';
import '../ui.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<Settings>();
    final games = settings.wins + settings.losses;
    final rate = games == 0 ? 0.0 : settings.wins / games;
    final colors = context.colors;

    Widget tile(IconData icon, Color color, int value, String label) => Expanded(
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon: icon, color: color),
            const SizedBox(height: 16),
            Text('$value', style: context.text.headlineLarge),
            Text(label, style: context.text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text('stats.title'.tr())),
      body: games == 0
          ? EmptyState(icon: Icons.emoji_events_rounded, text: 'stats.empty'.tr())
          : ListView(
              padding: pagePadding(context),
              children: [
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 180,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: rate),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: value,
                                strokeWidth: 16,
                                strokeCap: StrokeCap.round,
                                backgroundColor: colors.surfaceContainer,
                                color: winColor,
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${(value * 100).round()}%', style: context.text.displaySmall),
                                Text(
                                  'stats.winRate'.tr(),
                                  style: context.text.labelLarge?.copyWith(color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    tile(Icons.emoji_events_rounded, winColor, settings.wins, 'stats.won'.tr()),
                    const SizedBox(width: 14),
                    tile(Icons.close_rounded, loseColor, settings.losses, 'stats.lost'.tr()),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    tile(Icons.star_rounded, gold, settings.points, 'stats.points'.tr()),
                    const SizedBox(width: 14),
                    tile(Icons.military_tech_rounded, purple, settings.highscore, 'stats.best'.tr()),
                  ],
                ),
              ],
            ),
    );
  }
}
