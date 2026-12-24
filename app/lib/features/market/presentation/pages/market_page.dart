import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../providers/market_data_providers.dart';
import '../widgets/content_menu.dart';
import '../widgets/item_tile.dart';

class MarketPage extends StatelessWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context) => const BackScaffold(title: '책 장터', body: MarketList());
}

/// 책 목록. 커뮤니티 탭과 책 장터 화면이 함께 쓴다.
class MarketList extends ConsumerStatefulWidget {
  const MarketList({super.key});

  @override
  ConsumerState<MarketList> createState() => _MarketListState();
}

class _MarketListState extends ConsumerState<MarketList> {
  MarketFilter _filter = (query: '', onSaleOnly: true);
  var _loadingMore = false;

  Future<void> _refresh() async {
    try {
      ref.invalidate(marketListProvider(_filter));
      await ref.read(marketListProvider(_filter).future);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    await attempt(context, ref.read(marketListProvider(_filter).notifier).loadMore);
    if (mounted) setState(() => _loadingMore = false);
  }

  void _show({String? query, bool? onSaleOnly}) =>
      setState(() => _filter = (query: query ?? _filter.query, onSaleOnly: onSaleOnly ?? _filter.onSaleOnly));

  @override
  Widget build(BuildContext context) {
    final found = ref.watch(marketListProvider(_filter));
    return WriteScaffold(
      label: '책 올리기',
      onWrite: () => context.push('/market/write'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s12,
              children: [
                Text(
                  keepWords('다 쓴 책을 세종대 학생끼리 사고팔아요. 돈은 만나서 직접 주고받아요.'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                AppTextField(
                  hint: '책 제목이나 과목으로 찾아보세요',
                  textInputAction: TextInputAction.search,
                  onSubmitted: (text) => _show(query: text.trim()),
                ),
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: [
                    AppChip(label: '거래할 수 있는 책', selected: _filter.onSaleOnly, onTap: () => _show(onSaleOnly: true)),
                    AppChip(label: '전체', selected: !_filter.onSaleOnly, onTap: () => _show(onSaleOnly: false)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (found) {
              AsyncValue(:final value?, isReloading: false) => RefreshIndicator(
                onRefresh: _refresh,
                child: value.items.isEmpty
                    // 비어 있어도 당겨서 새로 고칠 수 있게 스크롤 안에 둔다
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            child: MessageView(
                              scene: SolidScene.gone,
                              message: _filter.query.isEmpty
                                  ? '아직 올라온 책이 없어요. 다 쓴 책을 올려 보세요.'
                                  : '맞는 책을 찾지 못했어요. 과목 이름으로도 찾아보세요.',
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        // 올리기 버튼이 마지막 책을 가리지 않게 비운다
                        padding: EdgeInsets.only(bottom: writeButtonSpace + MediaQuery.paddingOf(context).bottom),
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: value.items.length + (value.items.length < value.total ? 1 : 0),
                        separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
                        itemBuilder: (_, index) => index < value.items.length
                            ? ItemTile(item: value.items[index])
                            : Padding(
                                padding: const EdgeInsets.all(AppSpace.s20),
                                child: AppButton(
                                  label: '책 더 보기',
                                  neutral: true,
                                  onPressed: _loadingMore ? null : _loadMore,
                                ),
                              ),
                      ),
              ),
              AsyncValue(isLoading: true) => const SkeletonList(
                row: SkeletonRow(leading: 88, lines: [.8, .6, .3, .45]),
              ),
              AsyncValue(:final error?) => MessageView.error(
                error,
                onRetry: () => ref.invalidate(marketListProvider(_filter)),
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }
}
