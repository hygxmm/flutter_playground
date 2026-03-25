import 'update_store_config.dart';

class UpdateInfo {
  const UpdateInfo({
    required this.appName,
    required this.currentVersion,
    required this.latestVersion,
    required this.minimumSupportedVersion,
    required this.hasUpdate,
    required this.forceUpdate,
    required this.title,
    required this.releaseNotes,
    required this.publishedAt,
    required this.fallbackUrl,
    required this.apkUrl,
    required this.stores,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> json) {
    final stores = json['stores'];
    final releaseNotes = json['releaseNotes'];

    return UpdateInfo(
      appName: json['appName'] as String? ?? '',
      currentVersion: json['currentVersion'] as String? ?? '',
      latestVersion: json['latestVersion'] as String? ?? '',
      minimumSupportedVersion: json['minimumSupportedVersion'] as String? ?? '',
      hasUpdate: json['hasUpdate'] as bool? ?? false,
      forceUpdate: json['forceUpdate'] as bool? ?? false,
      title: json['title'] as String? ?? '',
      releaseNotes: releaseNotes is List
          ? releaseNotes.whereType<String>().toList(growable: false)
          : const <String>[],
      publishedAt: json['publishedAt'] as String? ?? '',
      fallbackUrl: json['fallbackUrl'] as String? ?? '',
      apkUrl: json['apkUrl'] as String? ?? '',
      stores: stores is Map<String, dynamic>
          ? UpdateStoreCollection.fromJson(stores)
          : const UpdateStoreCollection(
              ios: <String, UpdateStoreLink>{},
              android: <String, UpdateStoreLink>{},
              harmonyos: <String, UpdateStoreLink>{},
            ),
    );
  }

  final String appName;
  final String currentVersion;
  final String latestVersion;
  final String minimumSupportedVersion;
  final bool hasUpdate;
  final bool forceUpdate;
  final String title;
  final List<String> releaseNotes;
  final String publishedAt;
  final String fallbackUrl;
  final String apkUrl;
  final UpdateStoreCollection stores;

  UpdateInfo copyWith({
    String? appName,
    String? currentVersion,
    String? latestVersion,
    String? minimumSupportedVersion,
    bool? hasUpdate,
    bool? forceUpdate,
    String? title,
    List<String>? releaseNotes,
    String? publishedAt,
    String? fallbackUrl,
    String? apkUrl,
    UpdateStoreCollection? stores,
  }) {
    return UpdateInfo(
      appName: appName ?? this.appName,
      currentVersion: currentVersion ?? this.currentVersion,
      latestVersion: latestVersion ?? this.latestVersion,
      minimumSupportedVersion:
          minimumSupportedVersion ?? this.minimumSupportedVersion,
      hasUpdate: hasUpdate ?? this.hasUpdate,
      forceUpdate: forceUpdate ?? this.forceUpdate,
      title: title ?? this.title,
      releaseNotes: releaseNotes ?? this.releaseNotes,
      publishedAt: publishedAt ?? this.publishedAt,
      fallbackUrl: fallbackUrl ?? this.fallbackUrl,
      apkUrl: apkUrl ?? this.apkUrl,
      stores: stores ?? this.stores,
    );
  }
}
