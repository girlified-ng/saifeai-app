import 'dart:io';

import 'package:get_storage/get_storage.dart';
import 'package:girlified/data/services/digital_safeguard_service.dart';

class ProtectedAppOption {
  const ProtectedAppOption({
    required this.id,
    required this.label,
    required this.packageNames,
    required this.bundleIds,
    required this.icon,
  });

  final String id;
  final String label;
  final List<String> packageNames;
  final List<String> bundleIds;
  final String icon;
}

/// Persists which apps SaifeAI should monitor (Android accessibility / iOS shield).
class ProtectionAppStore {
  ProtectionAppStore._();

  static const String storageKey = 'protection_enabled_app_ids';

  static const List<ProtectedAppOption> availableApps = [
    ProtectedAppOption(
      id: 'tiktok',
      label: 'TikTok',
      packageNames: ['com.zhiliaoapp.musically', 'com.zhiliaoapp.musically.go'],
      bundleIds: ['com.zhiliaoapp.musically'],
      icon: '🎵',
    ),
    ProtectedAppOption(
      id: 'instagram',
      label: 'Instagram',
      packageNames: ['com.instagram.android', 'com.instagram.lite'],
      bundleIds: ['com.burbn.instagram'],
      icon: '📷',
    ),
    ProtectedAppOption(
      id: 'youtube',
      label: 'YouTube',
      packageNames: ['com.google.android.youtube'],
      bundleIds: ['com.google.ios.youtube'],
      icon: '▶️',
    ),
    ProtectedAppOption(
      id: 'twitter',
      label: 'Twitter / X',
      packageNames: ['com.twitter.android', 'com.x.android'],
      bundleIds: ['com.atebits.Tweetie2'],
      icon: '𝕏',
    ),
    ProtectedAppOption(
      id: 'snapchat',
      label: 'Snapchat',
      packageNames: ['com.snapchat.android'],
      bundleIds: ['com.toyopagroup.picaboo'],
      icon: '👻',
    ),
  ];

  static List<String> get defaultEnabledAppIds =>
      availableApps.map((app) => app.id).toList();

  static List<String> readEnabledAppIds() {
    final dynamic raw = GetStorage().read(storageKey);
    if (raw is! List) return List<String>.from(defaultEnabledAppIds);

    final List<String> ids = raw
        .map((e) => e.toString().trim())
        .where((id) => id.isNotEmpty)
        .toList();

    return ids.isEmpty ? List<String>.from(defaultEnabledAppIds) : ids;
  }

  static List<String> resolvePackageNames(List<String> enabledAppIds) {
    final Set<String> packages = {};
    for (final ProtectedAppOption app in availableApps) {
      if (enabledAppIds.contains(app.id)) {
        packages.addAll(app.packageNames);
      }
    }
    return packages.toList();
  }

  static List<String> resolveBundleIds(List<String> enabledAppIds) {
    final Set<String> bundleIds = {};
    for (final ProtectedAppOption app in availableApps) {
      if (enabledAppIds.contains(app.id)) {
        bundleIds.addAll(app.bundleIds);
      }
    }
    return bundleIds.toList();
  }

  static Future<void> saveAndSync(List<String> enabledAppIds) async {
    final List<String> normalized = enabledAppIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList();

    await GetStorage().write(storageKey, normalized);

    if (Platform.isIOS) {
      await DigitalSafeguardService().syncProtectedApps(
        resolveBundleIds(normalized),
      );
    } else {
      await DigitalSafeguardService().syncProtectedApps(
        resolvePackageNames(normalized),
      );
    }

    print(
      '[SAFETY_APPS] Saved ${normalized.length} protected apps '
      '(${Platform.isIOS ? resolveBundleIds(normalized).length : resolvePackageNames(normalized).length} native ids)',
    );
  }

  static Future<void> ensureDefaultsConfigured() async {
    final List<String> saved = readEnabledAppIds();
    await saveAndSync(saved);
  }
}
