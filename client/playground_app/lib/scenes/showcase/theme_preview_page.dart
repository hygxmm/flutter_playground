import 'package:flutter/material.dart';

class ThemePreviewPage extends StatelessWidget {
  const ThemePreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Theme Preview')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Primary', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(width: 120, height: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 24),
            Text('Surface', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(width: 120, height: 48, color: theme.colorScheme.surface),
          ],
        ),
      ),
    );
  }
}
