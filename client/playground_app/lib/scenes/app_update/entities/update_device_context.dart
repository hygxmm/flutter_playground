enum UpdatePlatform { ios, android, harmonyos }

enum DeviceBrand {
  apple('apple'),
  xiaomi('xiaomi'),
  huawei('huawei'),
  oppo('oppo'),
  vivo('vivo'),
  other('other');

  const DeviceBrand(this.key);

  final String key;

  static DeviceBrand fromRaw(String raw) {
    final normalized = raw.trim().toLowerCase();

    return DeviceBrand.values.firstWhere(
      (brand) => brand.key == normalized,
      orElse: () => DeviceBrand.other,
    );
  }
}

class UpdateDeviceContext {
  const UpdateDeviceContext({
    required this.platform,
    required this.brand,
    required this.currentVersion,
    required this.buildNumber,
  });

  final UpdatePlatform platform;
  final DeviceBrand brand;
  final String currentVersion;
  final String buildNumber;

  Map<String, String> toQueryParameters() {
    return <String, String>{
      'platform': platform.name,
      'brand': brand.key,
      'currentVersion': currentVersion,
      'buildNumber': buildNumber,
    };
  }

  UpdateDeviceContext copyWith({
    UpdatePlatform? platform,
    DeviceBrand? brand,
    String? currentVersion,
    String? buildNumber,
  }) {
    return UpdateDeviceContext(
      platform: platform ?? this.platform,
      brand: brand ?? this.brand,
      currentVersion: currentVersion ?? this.currentVersion,
      buildNumber: buildNumber ?? this.buildNumber,
    );
  }
}
