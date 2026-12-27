import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import 'club_parts.dart';

/// 아래에서 올라오는 판의 틀: 제목, 내용, 주 버튼, 닫기. 내용이 길면 가운데만 스크롤한다.
class ClubSheet extends StatelessWidget {
  const ClubSheet({
    super.key,
    required this.title,
    required this.children,
    this.about = '',
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String about;
  final List<Widget> children;

  /// 고르면 바로 닫히는 판이면 null이다.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(keepWords(title), style: Theme.of(context).textTheme.titleLarge)),
        if (about.isNotEmpty) ClubNote(about),
        const SizedBox(height: AppSpace.s12),
        Flexible(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        if (actionLabel case final label?) ...[
          AppButton(label: label, onPressed: onAction),
          const SizedBox(height: AppSpace.s8),
        ],
        AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
      ],
    ),
  );
}
