import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/inquiry.dart';
import '../providers/inquiry_data_providers.dart';

/// 내 문의. 보낸 것과 상태를 새것부터 보인다.
class MyInquiriesPage extends ConsumerWidget {
  const MyInquiriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackScaffold(
      title: '내 문의',
      // 로그인이 바뀐 직후에는 앞의 값을 보이지 않는다
      body: switch (ref.watch(inquiriesProvider)) {
        AsyncValue(value: (:final items, total: _)?, isReloading: false) when items.isEmpty => MessageView(
          message: '보낸 문의와 답변이\n여기에 모여요.',
          actionLabel: '문의하기',
          onAction: () => context.push('/me/inquiries/new'),
        ),
        AsyncValue(value: (:final items, :final total)?, isReloading: false) => AppRefreshView(
          onRefresh: () => ref.refresh(inquiriesProvider.future),
          slivers: [
            SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
              itemBuilder: (_, index) => _InquiryRow(items[index]),
            ),
            if (items.length < total)
              SliverToBoxAdapter(
                child: LoadMoreButton(label: '더 보기', onLoad: ref.read(inquiriesProvider.notifier).loadMore),
              ),
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonList(row: SkeletonRow(lines: [.75, .5])),
        AsyncValue(:final error?) => MessageView.error(
          error,
          title: '문의를 불러오지 못했어요',
          onRetry: () => ref.invalidate(inquiriesProvider),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _InquiryRow extends StatelessWidget {
  const _InquiryRow(this.inquiry);

  final Inquiry inquiry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/me/inquiries/${inquiry.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s6,
          children: [
            Text(inquiry.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.titleMedium),
            Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Text(
                    '${inquiry.type.label} · ${monthDay(seoulTime(inquiry.createdAt))}',
                    style: textTheme.labelSmall?.copyWith(color: context.colors.fgSubtle),
                  ),
                ),
                StateLabel(inquiry.stateLabel, active: inquiry.answer != null),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
