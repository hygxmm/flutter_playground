import '../scenes/conversation/network/conversation_api.dart';
import '../scenes/conversation/network/playground_api_config.dart';
import '../scenes/conversation/page/conversation_page.dart';
import '../scenes/conversation/repositories/conversation_repository.dart';
import '../scenes/auth/network/auth_api.dart';
import '../scenes/auth/page/auth_page.dart';
import '../scenes/auth/repositories/auth_repository.dart';
import '../scenes/auth/services/auth_token_store.dart';
import '../scenes/chat_room/network/chat_room_api.dart';
import '../scenes/chat_room/repositories/chat_room_repository.dart';
import '../scenes/heartbeat/network/heartbeat_api.dart';
import '../scenes/heartbeat/page/heartbeat_page.dart';
import '../scenes/heartbeat/repositories/heartbeat_repository.dart';
import '../scenes/app_update/network/app_update_api.dart';
import '../scenes/app_update/page/app_update_page.dart';
import '../scenes/app_update/repositories/app_update_repository.dart';
import '../scenes/app_update/services/platform_update_bridge.dart';
import '../scenes/app_update/services/update_resolution_service.dart';
import '../scenes/app_update/services/version_comparator.dart';
import '../scenes/im_playground/page/im_playground_page.dart';
import '../fireworks/fireworks_page.dart';
import '../scenes/showcase/theme_preview_page.dart';
import 'playground_entry.dart';

final playgroundEntries = <PlaygroundEntry>[
  PlaygroundEntry(
    title: '聊天室整合演示',
    description: '演练 JWT 登录、WebSocket 鉴权、心跳保活与公共聊天室。',
    builder: (context) {
      final tokenStore = SharedPrefsAuthTokenStore();
      return ImPlaygroundPage(
        authRepository: AuthRepository(
          api: AuthApi(
            config: PlaygroundApiConfig.runtime(),
            tokenStore: tokenStore,
          ),
          tokenStore: tokenStore,
        ),
        chatRoomRepository: ChatRoomRepository(
          api: ChatRoomApi(config: PlaygroundApiConfig.runtime()),
          tokenStore: tokenStore,
        ),
      );
    },
  ),
  PlaygroundEntry(
    title: '用户认证',
    description: '演练手机号验证码登录、Token 持久化与资料页退出登录。',
    builder: (context) {
      final tokenStore = SharedPrefsAuthTokenStore();
      return AuthPage(
        repository: AuthRepository(
          api: AuthApi(
            config: PlaygroundApiConfig.runtime(),
            tokenStore: tokenStore,
          ),
          tokenStore: tokenStore,
        ),
      );
    },
  ),
  PlaygroundEntry(
    title: '应用更新系统',
    description: '演练版本检查、品牌商店跳转、APK 下载与安装。',
    builder: (context) => AppUpdatePage(
      repository: AppUpdateRepository(
        api: AppUpdateApi(config: PlaygroundApiConfig.runtime()),
      ),
      bridge: MethodChannelPlatformUpdateBridge(),
      resolutionService: const UpdateResolutionService(
        comparator: VersionComparator(),
      ),
    ),
  ),
  PlaygroundEntry(
    title: '会话列表页',
    description: '自动请求 conversation 接口并展示骨架屏、列表和失败态。',
    builder: (context) => ConversationPage(
      repository: ConversationRepository(
        api: ConversationApi(config: PlaygroundApiConfig.runtime()),
      ),
    ),
  ),
  PlaygroundEntry(
    title: '心跳通信',
    description: '演练 WebSocket 连接状态、消息收发、日志与自动重连。',
    builder: (context) => HeartbeatPage(
      repository: HeartbeatRepository(
        api: HeartbeatApi(config: PlaygroundApiConfig.runtime()),
      ),
    ),
  ),
  PlaygroundEntry(
    title: '烟花秀',
    description: '游乐场专属的烟花演示项目，验证交互和动画表现。',
    builder: (context) => const FireworksPage(),
  ),
  PlaygroundEntry(
    title: 'Theme Preview',
    description: '验证 shared_ui 输出的主题可被游乐场独立消费。',
    builder: (context) => const ThemePreviewPage(),
  ),
];
