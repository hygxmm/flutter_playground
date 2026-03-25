import 'package:flutter/material.dart';

import '../../registry/playground_registry.dart';

class ShowcaseHomePage extends StatelessWidget {
  const ShowcaseHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flash IM Playground')),
      body: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: playgroundEntries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final entry = playgroundEntries[index];

          return ListTile(
            title: Text(entry.title),
            subtitle: Text(entry.description),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: entry.builder));
            },
          );
        },
      ),
    );
  }
}
