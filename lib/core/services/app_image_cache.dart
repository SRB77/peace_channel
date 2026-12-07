import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
// Transitive dependency via cached_network_image in pubspec.lock.
// ignore: depend_on_referenced_packages
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Shared disk/memory image cache configuration and prewarming helpers.
abstract final class AppImageCache {
  static final CacheManager instance = CacheManager(
    Config(
      'peace_channel_images',
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 150,
    ),
  );

  static final Set<String> _prewarmedUrls = <String>{};

  /// Prewarms up to [maxCount] non-empty, not-yet-prewarmed image [urls]
  /// into [instance] and Flutter's image cache.
  static void precacheUrls(
    BuildContext context,
    Iterable<String> urls, {
    int maxCount = 3,
  }) {
    if (!context.mounted || maxCount <= 0) return;

    var warmed = 0;
    for (final rawUrl in urls) {
      if (warmed >= maxCount) break;
      final url = rawUrl.trim();
      if (url.isEmpty || _prewarmedUrls.contains(url)) continue;

      if (_prewarmedUrls.length > 150) {
        _prewarmedUrls.clear();
      }
      _prewarmedUrls.add(url);
      warmed++;

      try {
        unawaited(
          precacheImage(
            CachedNetworkImageProvider(
              url,
              cacheManager: instance,
              maxWidth: 800,
            ),
            context,
          ).catchError((_) {}),
        );
      } catch (_) {
        // Ignore errors in widget tests or disposed contexts.
      }
    }
  }
}
