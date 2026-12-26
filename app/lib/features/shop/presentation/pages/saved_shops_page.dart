import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../providers/place_book.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import '../widgets/shop_lists.dart';
import '../widgets/shop_rows.dart';

/// 저장한 가게. 저장한 술집과 제휴만 하는 매장도 여기에서 바로 보인다.
class SavedShopsPage extends ConsumerWidget {
  const SavedShopsPage({super.key});

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final book = ref.read(placeBookProvider.notifier);
    try {
      await book.bring((await ref.refresh(savedShopsProvider.future)).items, again: true);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(savedShopsProvider), page = currentOf(async);
    return BackScaffold(
      title: '저장한 가게',
      body: AppRefreshView(
        onRefresh: () => _refresh(context, ref),
        slivers: [
          if (page == null)
            pendingShops(async, '가게를 불러오지 못했어요.', () => ref.invalidate(savedShopsProvider))
          else
            ...pagedShops(
              ref,
              page: page,
              shopOf: (shop) => shop,
              row: ShopRow.new,
              onMore: ref.read(savedShopsProvider.notifier).loadMore,
              empty: const ShopEmpty(
                icon: bookmarkPath,
                title: '마음에 드는 가게를 저장해 보세요',
                text: '가게 화면에서 “저장하기”를 누르면 여기에 모여요.',
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s32)),
        ],
      ),
    );
  }
}
