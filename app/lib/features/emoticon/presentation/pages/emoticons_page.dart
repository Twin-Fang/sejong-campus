import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/emoticon.dart';
import '../providers/emoticon_data_providers.dart';
import '../widgets/emoticon_image.dart';

/// 이모티콘 받기. 새로 나온 순서나 많이 받은 순서로 둘러본다.
class EmoticonsPage extends ConsumerStatefulWidget {
  const EmoticonsPage({super.key});

  @override
  ConsumerState<EmoticonsPage> createState() => _EmoticonsPageState();
}

class _EmoticonsPageState extends ConsumerState<EmoticonsPage> {
  EmoticonSort _sort = EmoticonSort.fresh;
  final _visited = <EmoticonSort>{};
  bool _isLoadingMore = false;

  Future<void> _refresh() async {
    try {
      ref.invalidate(emoticonPacksProvider(_sort));
      await ref.read(emoticonPacksProvider(_sort).future);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _more() async {
    setState(() => _isLoadingMore = true);
    await attempt(context, ref.read(emoticonPacksProvider(_sort).notifier).loadMore);
    if (mounted) setState(() => _isLoadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    // 한 번 본 순서는 듣고 있어야 버려지지 않아, 돌아왔을 때 받아 둔 목록이 바로 보인다
    for (final sort in _visited) {
      ref.listen(emoticonPacksProvider(sort), (_, _) {});
    }
    final state = ref.watch(emoticonPacksProvider(_sort));
    return BackScaffold(
      title: '이모티콘 받기',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.s12),
          child: AppLinkButton(label: '내 이모티콘', onPressed: () => context.push('/emoticons/mine')),
        ),
      ],
      body: WriteScaffold(
        label: '이모티콘 만들기',
        onWrite: () => context.push('/emoticons/new'),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, writeButtonSpace),
            children: [
              Text(keepWords('마음에 드는 이모티콘을 받아 채팅에서 보내 보세요.'), style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s16),
              Wrap(
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s8,
                children: [
                  for (final sort in EmoticonSort.values)
                    AppChip(
                      label: sort.label,
                      selected: _sort == sort,
                      onTap: () => setState(() {
                        _visited.add(_sort);
                        _sort = sort;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s20),
              ..._list(state),
            ],
          ),
        ),
      ),
    );
  }

  /// 칩 아래 목록 자리. 순서를 바꿔도 이 부분만 바뀐다.
  List<Widget> _list(AsyncValue<EmoticonPackPage> state) => switch (state) {
    AsyncValue(value: final page?) => _cards(page),
    AsyncValue(isLoading: true) => [
      Semantics(
        label: '불러오고 있어요',
        child: const Column(
          children: [
            Skeleton(height: 180, radius: AppRadius.r4),
            SizedBox(height: AppSpace.s16),
            Skeleton(height: 180, radius: AppRadius.r4),
          ],
        ),
      ),
    ],
    AsyncValue(:final error?) => [
      SizedBox(
        height: 320,
        child: MessageView.error(error, onRetry: () => ref.invalidate(emoticonPacksProvider(_sort))),
      ),
    ],
    _ => const [],
  };

  List<Widget> _cards(EmoticonPackPage page) {
    final packs = page.packs;
    return [
      if (packs.isEmpty)
        const SizedBox(
          height: 320,
          child: MessageView(scene: SolidScene.gone, message: '직접 그린 이모티콘을 첫 번째로 올려 보세요.'),
        ),
      // 글자를 크게 쓰면 높이가 달라져 두 개씩 줄로 놓는다
      for (var i = 0; i < packs.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s16,
            children: [
              Expanded(child: _Card(packs[i])),
              Expanded(child: i + 1 < packs.length ? _Card(packs[i + 1]) : const SizedBox.shrink()),
            ],
          ),
        ),
      if (packs.length < page.total) AppButton(label: '더 보기', neutral: true, onPressed: _isLoadingMore ? null : _more),
    ];
  }
}

class _Card extends StatelessWidget {
  const _Card(this.pack);

  final EmoticonPackSummary pack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = pack.isDefault
        ? '기본 이모티콘'
        : pack.isReceived
        ? '받았어요'
        : null;
    return PressScale(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push('/emoticons/${pack.id}'),
            child: LayoutBuilder(
              builder: (_, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EmoticonCover(pack.coverUrl, size: box.maxWidth),
                  const SizedBox(height: AppSpace.s10),
                  Text(keepWords(pack.name), style: textTheme.titleMedium?.copyWith(fontWeight: AppFont.bold)),
                  Text(keepWords(pack.maker), style: textTheme.bodyMedium),
                  if (state != null)
                    Text(
                      state,
                      style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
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
