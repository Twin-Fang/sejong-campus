import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/showcase.dart';
import '../../showcase_providers.dart';
import '../providers/showcase_data_providers.dart';
import '../widgets/showcase_poster.dart';

class ShowcaseListPage extends ConsumerStatefulWidget {
  const ShowcaseListPage({super.key});

  @override
  ConsumerState<ShowcaseListPage> createState() => _ShowcaseListPageState();
}

class _ShowcaseListPageState extends ConsumerState<ShowcaseListPage> {
  ShowcaseCategory? _category;

  /// 이 화면에서 이미 센 광고. 스크롤로 다시 보여도 한 번만 센다.
  final _seenAds = <String>{};

  Future<void> _refresh() async {
    try {
      ref.invalidate(showcaseListProvider);
      await ref.read(showcaseListProvider.future);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (!mounted) return;
      showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _apply() async {
    final sent = await context.push<bool>('/services/new');
    if (sent == true && mounted) unawaited(context.push('/services/mine'));
  }

  /// [isAd]는 소개에도 "광고"를 붙일지다.
  void _open(Showcase showcase, {required bool isAd}) => context.push('/services/${showcase.id}', extra: isAd);

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(showcaseListProvider);
    return BackScaffold(
      title: '세종 앱 모음',
      body: switch (list) {
        AsyncValue(value: final data?) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(onRefresh: _refresh, child: _content(data)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
              child: AppButton(label: '내 앱 올리기', onPressed: _apply),
            ),
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonPage(
          children: [
            SkeletonLine(.9),
            SkeletonFilter(hasSearch: false),
            Skeleton(height: 220, radius: AppRadius.r4),
            SizedBox(height: AppSpace.s12),
            Skeleton(height: 220, radius: AppRadius.r4),
            SizedBox(height: AppSpace.s12),
            Skeleton(height: 220, radius: AppRadius.r4),
          ],
        ),
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(showcaseListProvider)),
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _content(ShowcaseList data) {
    final textTheme = Theme.of(context).textTheme;
    final ad = data.ad;
    final shown = [
      for (final showcase in data.showcases)
        if (_category == null || showcase.category == _category) showcase,
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        Text(keepWords('세종대 생활에 쓸 만한 앱과 웹을 모았어요. 직접 만든 것도 올려 보세요.'), style: textTheme.bodyMedium),
        Align(
          alignment: Alignment.centerLeft,
          child: AppLinkButton(label: '내 신청 보기', arrow: true, onPressed: () => context.push('/services/mine')),
        ),
        if (ad != null) ...[_adPoster(ad), const SizedBox(height: AppSpace.s20)],
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final category in [null, ...ShowcaseCategory.values])
              AppChip(
                label: category?.label ?? '전체',
                selected: _category == category,
                onTap: () => setState(() => _category = category),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s32),
            child: Text('새 서비스가 올라오면 여기에 보여 드릴게요.', textAlign: TextAlign.center, style: textTheme.bodyMedium),
          ),
        for (final showcase in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s12),
            child: ShowcasePoster(
              showcase: showcase,
              // 광고 중인 서비스는 목록에서도 광고라고 알린다
              ad: showcase.id == ad?.showcase.id,
              onTap: () => _open(showcase, isAd: showcase.id == ad?.showcase.id),
            ),
          ),
      ],
    );
  }

  // 맨 위에 있어 만들어지면 화면에 보인다
  Widget _adPoster(ShowcaseAd ad) {
    if (_seenAds.add(ad.id)) unawaited(ref.read(showcaseRepositoryProvider).recordImpression(ad.id));
    return ShowcasePoster(
      showcase: ad.showcase,
      ad: true,
      onTap: () {
        unawaited(ref.read(showcaseRepositoryProvider).recordClick(ad.id));
        _open(ad.showcase, isAd: true);
      },
    );
  }
}
