import 'package:flutter/material.dart';

import '../../auth/entities/auth_user_profile.dart';
import '../../chat_room/controller/chat_room_controller.dart';
import '../controller/im_playground_view_state.dart';
import 'im_bottom_nav_bar.dart';
import 'im_chat_room_page.dart';
import 'im_profile_page.dart';

class ImShellPage extends StatelessWidget {
  const ImShellPage({
    super.key,
    required this.state,
    required this.profile,
    required this.chatRoomController,
    required this.onTabSelected,
    required this.onLogout,
  });

  final ImPlaygroundViewState state;
  final AuthUserProfile profile;
  final ChatRoomController chatRoomController;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      ImChatRoomPage(controller: chatRoomController),
      ImProfilePage(profile: profile, onLogout: onLogout),
    ];

    return Scaffold(
      body: IndexedStack(index: state.currentTabIndex, children: pages),
      bottomNavigationBar: ImBottomNavBar(
        currentIndex: state.currentTabIndex,
        onTap: onTabSelected,
      ),
    );
  }
}
