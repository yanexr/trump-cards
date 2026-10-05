import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../theme.dart';
import '../ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget step(int n, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: blue,
            child: Text(
              '$n',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: context.text.bodyLarge)),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text('about.title'.tr())),
      body: ListView(
        padding: pagePadding(context),
        children: [
          const AboutCard(),
          SectionTitle('rules.title'.tr()),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('rules.goal'.tr(), style: context.text.titleMedium),
                const SizedBox(height: 16),
                for (var i = 1; i <= 4; i++) step(i, 'rules.step$i'.tr()),
                Row(
                  children: [
                    const Icon(Icons.trending_up_rounded, color: winColor),
                    const SizedBox(width: 8),
                    Expanded(child: Text('rules.higher'.tr(), style: context.text.bodyMedium)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.trending_down_rounded, color: drawColor),
                    const SizedBox(width: 8),
                    Expanded(child: Text('rules.lower'.tr(), style: context.text.bodyMedium)),
                  ],
                ),
              ],
            ),
          ),
          SectionTitle('rules.modes'.tr()),
          Group(
            children: [
              Tile(
                icon: Icons.smart_toy_rounded,
                color: blue,
                title: 'home.single'.tr(),
                subtitle: 'rules.single'.tr(),
              ),
              Tile(
                icon: Icons.swap_horiz_rounded,
                color: green,
                title: 'friends.hotSeat'.tr(),
                subtitle: 'rules.hotSeat'.tr(),
              ),
              Tile(
                icon: Icons.phone_android_rounded,
                color: const Color(0xFF0EA5A0),
                title: 'friends.duo'.tr(),
                subtitle: 'rules.duo'.tr(),
              ),
              Tile(
                icon: Icons.public_rounded,
                color: purple,
                title: 'friends.online'.tr(),
                subtitle: 'rules.online'.tr(),
              ),
            ],
          ),
          SectionTitle('rules.tips'.tr()),
          Group(
            children: [
              Tile(icon: Icons.info_outline_rounded, color: blue, title: 'rules.tipInfo'.tr()),
              Tile(icon: Icons.photo_camera_rounded, color: purple, title: 'rules.tipImage'.tr()),
              Tile(icon: Icons.signal_cellular_alt_rounded, color: green, title: 'rules.tipHints'.tr()),
              Tile(icon: Icons.edit_rounded, color: drawColor, title: 'rules.tipCreate'.tr()),
            ],
          ),
        ],
      ),
    );
  }
}

class AboutCard extends StatelessWidget {
  const AboutCard({super.key});

  void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  /// Store pages to rate the app on: the device's own store, both on the web.
  static List<(String?, String)> get _stores => switch (defaultTargetPlatform) {
    _ when kIsWeb => [('Google Play', playStoreUrl), ('App Store', appStoreUrl)],
    TargetPlatform.iOS || TargetPlatform.macOS => [(null, '$appStoreUrl?action=write-review')],
    _ => [(null, playStoreUrl)],
  };

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            children: [
              Image.asset('assets/images/logo.png', height: 110),
              const SizedBox(height: 4),
              FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) => Text(
                  'settings.version'.tr(args: [snapshot.data?.version ?? '']),
                  style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 14),
              Text('about.text'.tr(), textAlign: TextAlign.center, style: context.text.bodyLarge),
            ],
          ),
        ),
        const Divider(indent: 18, endIndent: 18),
        for (final (store, url) in _stores)
          Tile(
            icon: Icons.star_rounded,
            color: gold,
            title: 'about.rate'.tr(),
            subtitle: store,
            onTap: () => _open(url),
            trailing: Icon(Icons.chevron_right_rounded, color: context.colors.onSurfaceVariant),
          ),
        for (final (icon, color, label, onTap) in [
          (Icons.code_rounded, context.colors.onSurface, 'GitHub', () => _open(repoUrl)),
          (Icons.shield_rounded, green, 'about.privacy'.tr(), () => _open(privacyUrl)),
          (
            Icons.description_rounded,
            blue,
            'about.licenses'.tr(),
            () => showLicensePage(context: context, applicationName: 'Trump Cards'),
          ),
        ])
          Tile(
            icon: icon,
            color: color,
            title: label,
            onTap: onTap,
            trailing: Icon(Icons.chevron_right_rounded, color: context.colors.onSurfaceVariant),
          ),
        const SizedBox(height: 6),
      ],
    ),
  );
}
