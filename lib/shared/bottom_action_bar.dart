import 'package:flutter/material.dart';

/// Raised strip that keeps a screen's main actions above the system bar.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -3)),
          ],
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.15))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: child),
        ),
      );
}
