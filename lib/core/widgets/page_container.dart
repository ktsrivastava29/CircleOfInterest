import 'package:flutter/material.dart';

import '../responsive/breakpoints.dart';

/// Centers content and caps its width so wide screens stay readable.
class PageContainer extends StatelessWidget {
  const PageContainer({super.key, required this.child, this.maxWidth = Breakpoints.maxContent});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
