class UpdateStoreLink {
  const UpdateStoreLink({required this.name, required this.url});

  factory UpdateStoreLink.fromJson(Map<String, dynamic> json) {
    return UpdateStoreLink(
      name: json['name'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }

  final String name;
  final String url;
}

class UpdateStoreCollection {
  const UpdateStoreCollection({
    required this.ios,
    required this.android,
    required this.harmonyos,
  });

  factory UpdateStoreCollection.fromJson(Map<String, dynamic> json) {
    return UpdateStoreCollection(
      ios: _parseGroup(json['ios']),
      android: _parseGroup(json['android']),
      harmonyos: _parseGroup(json['harmonyos']),
    );
  }

  final Map<String, UpdateStoreLink> ios;
  final Map<String, UpdateStoreLink> android;
  final Map<String, UpdateStoreLink> harmonyos;

  static Map<String, UpdateStoreLink> _parseGroup(dynamic value) {
    if (value is! Map<String, dynamic>) {
      return const <String, UpdateStoreLink>{};
    }

    return value.map((key, raw) {
      if (raw is! Map<String, dynamic>) {
        return MapEntry(key, const UpdateStoreLink(name: '', url: ''));
      }

      return MapEntry(key, UpdateStoreLink.fromJson(raw));
    });
  }
}
