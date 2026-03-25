class PlaygroundApiConfig {
  const PlaygroundApiConfig({this.baseUrl = defaultBaseUrl});

  static const String environmentKey = 'PLAYGROUND_API_BASE_URL';
  static const String defaultBaseUrl = 'http://192.168.1.34:7000';

  factory PlaygroundApiConfig.runtime({String? environmentBaseUrl}) {
    final resolvedBaseUrl =
        (environmentBaseUrl ?? const String.fromEnvironment(environmentKey))
            .trim();

    return PlaygroundApiConfig(
      baseUrl: resolvedBaseUrl.isEmpty ? defaultBaseUrl : resolvedBaseUrl,
    );
  }

  final String baseUrl;
}
