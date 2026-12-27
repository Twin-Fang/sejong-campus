import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/notice_category.dart';
import 'category_icon.dart';

/// 분야를 고르지 않은 전체의 아이콘.
const allCategoriesPath = 'M4 6h16M4 12h16M4 18h16';
const _tileHeight = 56.0;

/// 공지 분야를 한눈에 보고 하나를 고르는 판. 내 관심 분야를 먼저 보인다.
/// 고르면 (분야,)를 돌려주고, 전체는 (null,)이다. 그냥 닫으면 null이다.
class CategorySheet extends ConsumerWidget {
  const CategorySheet({super.key, required this.selected, this.categories = NoticeCategory.values});

  final NoticeCategory? selected;

  /// 고를 수 있는 분야.
  final List<NoticeCategory> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final interests = ref.watch(meProvider).value?.interests ?? const <NoticeCategory>[];
    final mine = interests.where(categories.contains).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Semantics(header: true, child: Text('어떤 공지를 볼까요?', style: Theme.of(context).textTheme.titleLarge)),
          _tile(context, null),
          if (mine.isNotEmpty) ...[_label(context, '내 관심 분야'), ..._rows(context, mine), _label(context, '다른 분야')],
          ..._rows(context, [
            for (final category in categories)
              if (!mine.contains(category)) category,
          ]),
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s8),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
  );

  // 한 줄에 둘씩. 글자를 크게 쓰면 두 칸의 높이가 같이 늘어난다
  List<Widget> _rows(BuildContext context, List<NoticeCategory> categories) => [
    for (var i = 0; i < categories.length; i += 2)
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s8,
          children: [
            Expanded(child: _tile(context, categories[i])),
            Expanded(child: i + 1 < categories.length ? _tile(context, categories[i + 1]) : const SizedBox.shrink()),
          ],
        ),
      ),
  ];

  Widget _tile(BuildContext context, NoticeCategory? category) {
    final colors = context.colors;
    final picked = category == selected;
    final color = picked ? AppColors.onSolid : colors.fgNeutral;
    return Semantics(
      button: true,
      selected: picked,
      child: Material(
        color: picked ? colors.fgBrand : colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(AppRadius.r4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            Navigator.pop(context, (category,));
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _tileHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  if (category case final chosen?)
                    // 크림슨 바탕에서는 색 아이콘이 묻혀 흰 원 위에 놓는다
                    CircleAvatar(
                      radius: AppSpace.s16,
                      backgroundColor: picked ? AppColors.onSolid : Colors.transparent,
                      child: CategoryIcon(chosen, size: AppSize.rowIcon),
                    )
                  else
                    LineIcon(allCategoriesPath, color: picked ? color : colors.fgMuted),
                  Expanded(
                    child: Text(
                      keepWords(category?.label ?? '전체'),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: color, fontWeight: AppFont.bold, height: 1.3),
                    ),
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
