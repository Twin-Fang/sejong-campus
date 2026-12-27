import 'package:flutter/material.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import 'auth_layout.dart';

// 여섯 개만 먼저 보이고 나머지는 "더 보기"로 편다
const _first = 6;

/// 첫 설정의 둘째 단계: 관심 분야를 고른다. 고른 순서를 지킨다.
class PickStep extends StatefulWidget {
  const PickStep({
    super.key,
    required this.header,
    required this.picked,
    required this.onChanged,
    required this.onPrev,
    required this.onNext,
  });

  final Widget header;
  final List<NoticeCategory> picked;
  final ValueChanged<List<NoticeCategory>> onChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  State<PickStep> createState() => _PickStepState();
}

class _PickStepState extends State<PickStep> {
  // 뒤에서 돌아왔을 때 고른 분야가 접힌 쪽에 있으면 펼쳐 둔다
  late bool _showAll = widget.picked.any((category) => category.index >= _first);

  void _toggle(NoticeCategory category) {
    AppHaptics.select();
    final picked = widget.picked;
    widget.onChanged(picked.contains(category) ? ([...picked]..remove(category)) : [...picked, category]);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final count = widget.picked.length;
    return AuthLayout(
      header: widget.header,
      footer: [
        PrevNextRow(
          prev: AppButton(label: '이전', neutral: true, onPressed: widget.onPrev),
          next: AppButton(label: count == 0 ? '다음' : '$count개 골랐어요 · 다음', onPressed: count == 0 ? null : widget.onNext),
        ),
      ],
      children: [
        Text('어떤 소식이 궁금해요?', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        Text('하나만 골라도 돼요.', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s20),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: AppSpace.s6,
            runSpacing: AppSpace.s6,
            children: [
              for (final category in NoticeCategory.values.take(_showAll ? NoticeCategory.values.length : _first))
                SizedBox(
                  // 한 줄에 셋. 나눗셈 오차로 줄이 넘어가지 않게 조금 덜 준다
                  width: (constraints.maxWidth - 13) / 3,
                  child: _PickTile(
                    category: category,
                    selected: widget.picked.contains(category),
                    onTap: () => _toggle(category),
                  ),
                ),
            ],
          ),
        ),
        if (!_showAll) ...[
          const SizedBox(height: AppSpace.s8),
          Center(
            child: AppLinkButton(label: '다른 분야 더 보기', onPressed: () => setState(() => _showAll = true)),
          ),
        ],
      ],
    );
  }
}

class _PickTile extends StatelessWidget {
  const _PickTile({required this.category, required this.selected, required this.onTap});

  final NoticeCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? AppColors.onSolid : colors.fgNeutral;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.fgBrand : colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(AppRadius.r4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 100),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s14, AppSpace.s4, AppSpace.s10),
              child: Column(
                spacing: AppSpace.s8,
                children: [
                  // 크림슨 바탕에서는 색 아이콘이 묻혀 흰 원 위에 놓는다
                  CircleAvatar(
                    radius: AppSpace.s24,
                    backgroundColor: selected ? AppColors.onSolid : Colors.transparent,
                    child: CategoryIcon(category),
                  ),
                  Text(
                    category.label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color, fontWeight: AppFont.bold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
