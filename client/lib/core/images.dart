import 'dart:convert';
import 'dart:io' show Directory, File;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Photos picked from the device. They are kept at high quality in the app's
/// storage (or as data URL on the web) and only shrunk when sent to other
/// players.
class LocalImages {
  static late final Directory _dir;

  static Future<void> init() async {
    if (kIsWeb) return;
    final base = await getApplicationSupportDirectory();
    _dir = await Directory('${base.path}/card_images').create(recursive: true);
  }

  static Future<String?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    return file == null ? null : save(await file.readAsBytes());
  }

  static Future<String> save(Uint8List bytes, {String mime = 'image/jpeg'}) async {
    if (kIsWeb) return 'data:$mime;base64,${base64Encode(bytes)}';
    final name = '${DateTime.now().microsecondsSinceEpoch}.${mime.endsWith('png') ? 'png' : 'jpg'}';
    await File('${_dir.path}/$name').writeAsBytes(bytes);
    return 'local:$name';
  }

  static File _file(String path) => File('${_dir.path}/${path.substring(6)}');

  static Future<Uint8List?> bytes(String path) async {
    try {
      if (path.startsWith('local:')) return await _file(path).readAsBytes();
      if (path.startsWith('data:')) return UriData.parse(path).contentAsBytes();
    } catch (_) {}
    return null;
  }

  static Future<void> delete(String path) async {
    if (kIsWeb || !path.startsWith('local:')) return;
    try {
      await _file(path).delete();
    } catch (_) {}
  }

  /// A small version of the image that is cheap to send to other players.
  static Future<String?> forNetwork(String path) async {
    final source = await bytes(path);
    if (source == null) return null;
    final small = await compute(_shrink, source);
    return 'data:image/jpeg;base64,${base64Encode(small)}';
  }

  static Uint8List _shrink(Uint8List bytes) {
    final image = img.decodeImage(bytes)!;
    final small = image.width > 640 ? img.copyResize(image, width: 640) : image;
    return img.encodeJpg(small, quality: 80);
  }
}

final _dataCache = <String, Uint8List>{};

/// Pictures other players sent for their custom cards, by `peer:<card id>`.
final peerImages = ValueNotifier<Map<String, Uint8List>>({});

/// Shows a card image from any supported source: bundled asset, http(s) URL,
/// data URL or a photo stored on the device. Anything else is a placeholder.
class CardImage extends StatelessWidget {
  const CardImage(this.path, {super.key, this.fit = BoxFit.cover, this.cacheWidth = 960, this.fallback});

  final String path;
  final BoxFit fit;
  final int cacheWidth;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final placeholder =
        fallback ??
        ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Icon(Icons.image_outlined, color: Theme.of(context).colorScheme.outline),
        );
    Widget error(BuildContext _, Object _, StackTrace? _) => placeholder;

    if (path.startsWith('assets/')) {
      return Image.asset(path, fit: fit, cacheWidth: cacheWidth, errorBuilder: error);
    }
    if (path.startsWith('data:')) {
      final bytes = _dataCache.putIfAbsent(path, () => UriData.parse(path).contentAsBytes());
      return Image.memory(bytes, fit: fit, cacheWidth: cacheWidth, errorBuilder: error);
    }
    if (path.startsWith('peer:')) {
      return ValueListenableBuilder(
        valueListenable: peerImages,
        builder: (_, images, _) {
          final bytes = images[path];
          return bytes == null
              ? placeholder
              : Image.memory(bytes, fit: fit, cacheWidth: cacheWidth, errorBuilder: error);
        },
      );
    }
    if (path.startsWith('local:') && !kIsWeb) {
      return Image.file(LocalImages._file(path), fit: fit, cacheWidth: cacheWidth, errorBuilder: error);
    }
    if (Uri.tryParse(path)?.hasAuthority ?? false) {
      if (kIsWeb) {
        return Image.network(
          path,
          fit: fit,
          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          errorBuilder: error,
          loadingBuilder: (_, child, progress) => progress == null ? child : placeholder,
        );
      }
      return CachedNetworkImage(
        imageUrl: path,
        fit: fit,
        memCacheWidth: cacheWidth,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      );
    }
    return placeholder;
  }
}
