import 'package:web_socket_channel/web_socket_channel.dart';

import '../../conversation/network/playground_api_config.dart';

abstract class ChatRoomApiClient {
  String get endpoint;

  Future<ChatRoomApiSession> open();
}

abstract class ChatRoomApiSession {
  Stream<String> get messages;

  Future<void> send(String message);

  Future<void> close();
}

class ChatRoomApi implements ChatRoomApiClient {
  ChatRoomApi({PlaygroundApiConfig config = const PlaygroundApiConfig()})
    : endpoint = _resolveEndpoint(config.baseUrl);

  @override
  final String endpoint;

  @override
  Future<ChatRoomApiSession> open() async {
    final channel = WebSocketChannel.connect(Uri.parse(endpoint));
    await channel.ready;
    return _WebSocketChatRoomSession(channel);
  }

  static String _resolveEndpoint(String baseUrl) {
    final uri = Uri.parse(baseUrl);
    final path = uri.path.isEmpty || uri.path == '/'
        ? '/chat_room/ws'
        : '${uri.path}/chat_room/ws';

    return uri
        .replace(
          scheme: uri.scheme == 'https' ? 'wss' : 'ws',
          path: path,
          query: null,
          fragment: null,
        )
        .toString();
  }
}

class _WebSocketChatRoomSession implements ChatRoomApiSession {
  const _WebSocketChatRoomSession(this._channel);

  final WebSocketChannel _channel;

  @override
  Stream<String> get messages {
    return Stream<String>.multi((controller) {
      final subscription = _channel.stream.listen(
        (dynamic event) {
          if (event is String) {
            controller.add(event);
          }
        },
        onError: controller.addError,
        onDone: controller.close,
      );

      controller.onCancel = () => subscription.cancel();
    });
  }

  @override
  Future<void> close() async {
    await _channel.sink.close();
  }

  @override
  Future<void> send(String message) async {
    _channel.sink.add(message);
  }
}
