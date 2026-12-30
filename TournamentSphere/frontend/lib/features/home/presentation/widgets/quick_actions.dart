import 'package:flutter/material.dart';

import '../../../organizer/presentation/host_page.dart';

/// Entry points into the main flows. Destinations are wired as screens land.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  static const _actions = [
    (Icons.person, 'Singles'),
    (Icons.people, 'Doubles'),
    (Icons.wc, 'Mixed'),
    (Icons.add_circle_outline, 'Host a tournament'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (icon, label) = _actions[i];
          return ActionChip(
            avatar: Icon(icon, size: 18),
            label: Text(label),
            onPressed: () => i == _actions.length - 1
                ? HostPage.open(context)
                : ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('$label filter — coming next'))),
          );
        },
      ),
    );
  }
}
