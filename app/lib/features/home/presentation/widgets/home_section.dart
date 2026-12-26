import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/widgets/category_icon.dart';

const _sidePadding = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 홈의 한 구역. 굵은 선으로 앞 구역과 나누고 제목 옆에 다른 화면으로 가는 글을 둘 수 있다.
class HomeSection extends StatelessWidget {
  const HomeSection({
    super.key,
    required this.title,
    required this.child,
    this.childPadding = _sidePadding,
    this.linkLabel,
    this.onLink,
    this.action,
  });

  final String title;
  final Widget child;

  /// 줄마다 누르는 자리가 달라 스스로 여백을 두는 내용이면 [EdgeInsets.zero]를 준다.
  final EdgeInsets childPadding;
  final String? linkLabel;
  final VoidCallback? onLink;

  /// 제목 옆에 링크 대신 두는 단추.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final label = linkLabel;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.bgBasement, width: 8)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s16,
          children: [
            // 큰 글자에서는 링크가 제목 아래로 간다
            Padding(
              padding: _sidePadding,
              child: OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                  if (label != null) AppLinkButton(label: label, onPressed: onLink, arrow: true),
                  ?action,
                ],
              ),
            ),
            Padding(padding: childPadding, child: child),
          ],
        ),
      ),
    );
  }
}

/// 큰 글자를 쓰는지. 나란히 둔 것을 위아래로 놓고 제목을 자르지 않는다.
bool usesLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1.3;

/// 비었을 때 구역 안에 보이는 글.
class SectionNote extends StatelessWidget {
  const SectionNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.bodyMedium);
}

/// 홈의 공지 한 줄: 분류 아이콘, 글, 오른쪽 것([trailing]).
class HomeRow extends StatelessWidget {
  const HomeRow({super.key, required this.notice, required this.onTap, required this.children, this.trailing});

  final Notice notice;
  final VoidCallback onTap;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            LineIcon(notice.category.iconPath),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpace.s2, children: children),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
