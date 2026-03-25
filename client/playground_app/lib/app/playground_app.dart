import 'package:flash_im_shared_ui/flash_im_shared_ui.dart';
import 'package:flutter/material.dart';

import '../scenes/showcase/showcase_home_page.dart';

class PlaygroundApp extends StatelessWidget {
  const PlaygroundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flash IM Playground',
      theme: buildFlashImDarkTheme(),
      home: const ShowcaseHomePage(),
    );
  }
}
