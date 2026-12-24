import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/cafeteria.dart';
import '../providers/campus_guide_data_providers.dart';
import '../widgets/fact_row.dart';
import '../widgets/folded.dart';

final _digits = RegExp(r'^\d+$');

String _price(String won) => _digits.hasMatch(won) ? '${commaText(int.parse(won))}원' : won;

/// 교내 식당: 영업시간과 메뉴.
class CafeteriaPage extends ConsumerWidget {
  const CafeteriaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cafeterias = ref.watch(cafeteriasProvider);
    return BackScaffold(
      title: '교내 식당',
      body: switch (cafeterias) {
        AsyncValue(value: final rows?) => ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.s32),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s16),
              child: MutedText('메뉴판 기준이에요. 영업시간은 학교 식당안내를 옮겼어요.'),
            ),
            for (final cafeteria in rows) ...[const SectionGap(), _CafeteriaBlock(cafeteria)],
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonSections(),
        AsyncValue(:final error?) => MessageView.error(
          error,
          title: '식당 정보를 불러오지 못했어요',
          onRetry: () => ref.invalidate(cafeteriasProvider),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _CafeteriaBlock extends StatelessWidget {
  const _CafeteriaBlock(this.cafeteria);

  final Cafeteria cafeteria;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget hours(String text) => Text(keepWords(text), style: textTheme.bodyLarge);
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: AppSpace.s12,
            children: [
              Expanded(
                child: Semantics(header: true, child: Text(cafeteria.name, style: textTheme.titleLarge)),
              ),
              AppLinkButton(
                label: '지도에서 보기',
                arrow: true,
                onPressed: () =>
                    context.push(Uri(path: '/map', queryParameters: {'building': cafeteria.building}).toString()),
              ),
            ],
          ),
          Text('${cafeteria.building} ${cafeteria.floor}', style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s12),
          FactRow('학기중', hours(cafeteria.semesterHours)),
          FactRow('방학중', hours(cafeteria.vacationHours)),
          const SizedBox(height: AppSpace.s8),
          ..._menus(context),
        ],
      ),
    );
  }

  // 날마다 바뀌는 식단은 오늘부터의 것만 보이고, 늘 파는 메뉴는 접어 둔다
  List<Widget> _menus(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = seoulNow();
    final today = DateTime(now.year, now.month, now.day);
    final menus = [
      for (final menu in cafeteria.menus)
        if (menu.date == null || !menu.date!.isBefore(today)) menu,
    ];
    if (menus.isEmpty) return const [MutedText('메뉴는 가게에서 확인해 주세요.')];
    if (menus.first.date != null) {
      return [
        for (final CafeteriaMenu(:date, :meal, :name, :price) in menus) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${date == null ? '' : monthDay(date)} ${meal ?? ''}'.trim(),
                  style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand),
                ),
                Text(keepWords(name), style: textTheme.bodyLarge),
                if (price.isNotEmpty) Text(_price(price), style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ];
    }
    return [
      Folded(
        title: '메뉴 ${menus.length}개 보기',
        children: [
          for (final menu in menus) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              child: Row(
                spacing: AppSpace.s16,
                children: [
                  Expanded(child: Text(keepWords(menu.name), style: textTheme.bodyLarge)),
                  Text(_price(menu.price), style: textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ],
      ),
    ];
  }
}
