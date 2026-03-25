import 'package:flutter/material.dart';
import 'package:flash_im_shared_ui/flash_im_shared_ui.dart';

import 'package:flash_im/home/home_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const homeRoute = '/';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flash IM',
      theme: buildFlashImDarkTheme(),
      initialRoute: homeRoute,
      routes: {homeRoute: (context) => const HomePage()},
    );
  }
}
