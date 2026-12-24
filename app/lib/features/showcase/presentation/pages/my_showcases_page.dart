import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/showcase.dart';
import '../../showcase_providers.dart';
import '../providers/showcase_data_providers.dart';

/// 내 신청. 상태와 반려 이유를 보고, 고치거나 지운다.
class MyShowcasesPage extends ConsumerWidget {
  const MyShowcasesPage({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref, Showcase showcase) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${showcase.name} 신청을 지울까요?',
      message: '지우면 되돌릴 수 없어요.',
      confirmLabel: '지우기',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(showcaseRepositoryProvider).delete(showcase.id);
      if (!context.mounted) return;
      showNotice(context, '지웠어요');
      ref.invalidate(myShowcasesProvider);
      ref.invalidate(showcaseListProvider);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myShowcasesProvider);
    void apply() => context.push('/services/new');
    return BackScaffold(
      title: '내 신청',
      // 로그인이 바뀐 직후에는 앞의 값을 보이지 않는다
      body: switch (mine) {
        AsyncValue(value: final items?, isReloading: false) when items.isEmpty => MessageView(
          scene: SolidScene.gone,
          message: '내가 만든 앱과 사이트를 학생들에게 알려 보세요.',
          actionLabel: '내 앱 올리기',
          onAction: apply,
        ),
        AsyncValue(value: final items?, isReloading: false) => Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
                itemBuilder: (_, index) =>
                    _MyRow(item: items[index], onDelete: () => _delete(context, ref, items[index].showcase)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
              child: AppButton(label: '내 앱 올리기', onPressed: apply),
            ),
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonList(row: SkeletonRow(lines: [.75, .5, .35])),
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(myShowcasesProvider)),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _MyRow extends StatelessWidget {
  const _MyRow({required this.item, required this.onDelete});

  final MyShowcase item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final showcase = item.showcase;
    final rejected = item.status == ShowcaseStatus.rejected;
    final reason = item.rejectReason;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s4,
        children: [
          Text(
            item.status.label,
            style: textTheme.bodyMedium?.copyWith(color: rejected ? colors.fgCritical : colors.fgMuted),
          ),
          Text(keepWords(showcase.name), style: textTheme.titleLarge),
          Text(keepWords(showcase.summary), style: textTheme.bodyMedium),
          if (reason != null) Text(keepWords('반려한 까닭: $reason'), style: textTheme.bodyLarge),
          Wrap(
            spacing: AppSpace.s20,
            children: [
              if (item.status == ShowcaseStatus.approved)
                AppLinkButton(label: '소개 보기', onPressed: () => context.push('/services/${showcase.id}')),
              AppLinkButton(label: '고치기', onPressed: () => context.push('/services/mine/${showcase.id}')),
              AppLinkButton(label: '지우기', onPressed: onDelete),
            ],
          ),
        ],
      ),
    );
  }
}
