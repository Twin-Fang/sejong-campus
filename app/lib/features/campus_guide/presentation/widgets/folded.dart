import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';

/// 누르면 펼쳐지는 덩어리. 학과와 메뉴처럼 긴 목록을 접어 둔다.
class Folded extends StatelessWidget {
  const Folded({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: AppSpace.s8),
    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
    shape: const Border(),
    collapsedShape: const Border(),
    children: children,
  );
}
