import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import 'detail_layout.dart';

/// 화면 끝에서 관련 있는 것으로 이어 주는 구역. 옆 여백 20 안에 놓는다. 보일 것이 없으면 부르는 쪽에서 구역째 그리지 않는다.
class Related extends StatelessWidget {
  const Related({super.key, this.title, this.top = AppSpace.s28, required this.children});

  final String? title;

  /// 굵은 선 위의 여백.
  final double top;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(height: top),
      // 굵은 선은 옆 여백을 넘어 화면 끝까지 긋는다
      SizedBox(
        height: 8,
        child: OverflowBox(maxWidth: MediaQuery.sizeOf(context).width, child: const SectionGap()),
      ),
      const SizedBox(height: AppSpace.s20),
      if (title case final title?)
        Semantics(header: true, child: Text(keepWords(title), style: Theme.of(context).textTheme.titleLarge)),
      for (final (index, child) in children.indexed) ...[if (index > 0) const Divider(), child],
      const SizedBox(height: AppSpace.s16),
    ],
  );
}

/// 다른 화면으로 가는 줄의 끝에 붙는 화살표.
class RelatedArrow extends StatelessWidget {
  const RelatedArrow({super.key});

  @override
  Widget build(BuildContext context) => LineIcon('M9 6l6 6-6 6', size: AppSpace.s20, color: context.colors.fgSubtle);
}

/// 이어 주는 구역의 한 줄: 제목, 아래의 작은 글, 오른쪽에 붙는 것.
class RelatedRow extends StatelessWidget {
  const RelatedRow({super.key, required this.title, required this.onTap, this.leading, this.note, this.trailing});

  final String title;
  final VoidCallback onTap;
  final Widget? leading;
  final String? note;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // 글자가 크면 제목이 한두 자만 남아 자르지 않고, 오른쪽에 붙는 것은 아래로 내린다
    final isLarge = usesLargeText(context);
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              ?leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLarge ? keepWords(title) : title,
                      maxLines: isLarge ? null : 1,
                      overflow: isLarge ? null : TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                    if (note case final note?)
                      Text(note, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle)),
                    if (isLarge) ?trailing,
                  ],
                ),
              ),
              if (!isLarge) ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
