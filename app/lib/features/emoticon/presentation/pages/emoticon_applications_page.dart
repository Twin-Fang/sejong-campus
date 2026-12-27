import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/emoticon.dart';
import '../../emoticon_providers.dart';
import '../providers/emoticon_data_providers.dart';
import '../widgets/emoticon_image.dart';

/// 내가 만들어 신청한 묶음. 상태와 받은 학생 수를 보고, 고치거나 내린다.
class EmoticonApplicationsPage extends ConsumerWidget {
  const EmoticonApplicationsPage({super.key});

  Future<void> _takeDown(BuildContext context, WidgetRef ref, MyEmoticonPack pack) async {
    final isOpen = pack.status == EmoticonStatus.approved;
    final confirmed = await showConfirmDialog(
      context,
      title: isOpen ? '이 이모티콘을 내릴까요?' : '신청을 지울까요?',
      message: isOpen ? '새로 받을 수 없게 돼요. 이미 받은 학생은 계속 쓸 수 있어요. 다시 올리려면 새로 신청해 주세요.' : '올린 그림도 함께 지워요. 되돌릴 수 없어요.',
      confirmLabel: isOpen ? '내리기' : '지우기',
    );
    if (!confirmed || !context.mounted) return;
    if (!await attempt(context, () => ref.read(emoticonRepositoryProvider).takeDown(pack.id)) || !context.mounted) {
      return;
    }
    showNotice(context, isOpen ? '이모티콘을 내렸어요' : '신청을 지웠어요');
    ref.invalidate(emoticonApplicationsProvider);
    refreshReceived(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void create() => context.push('/emoticons/new');
    return BackScaffold(
      title: '내가 만든 이모티콘',
      // 로그인이 바뀐 직후에는 앞의 값을 보이지 않는다
      body: switch (ref.watch(emoticonApplicationsProvider)) {
        AsyncValue(value: final packs?, isReloading: false) when packs.isEmpty => MessageView(
          scene: SolidScene.gone,
          message: '직접 그린 그림을 이모티콘으로 올려 보세요.',
          actionLabel: '이모티콘 만들기',
          onAction: create,
        ),
        AsyncValue(value: final packs?, isReloading: false) => Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                itemCount: packs.length,
                separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
                itemBuilder: (_, index) =>
                    _Row(pack: packs[index], onTakeDown: () => _takeDown(context, ref, packs[index])),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
              child: AppButton(label: '이모티콘 만들기', onPressed: create),
            ),
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonList(row: SkeletonRow(leading: 64)),
        AsyncValue(:final error?) => MessageView.error(
          error,
          onRetry: () => ref.invalidate(emoticonApplicationsProvider),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.pack, required this.onTakeDown});

  final MyEmoticonPack pack;
  final VoidCallback onTakeDown;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOpen = pack.status == EmoticonStatus.approved, isWaiting = pack.status.isWaiting;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s14,
        children: [
          EmoticonCover(pack.emoticons.firstOrNull?.url, size: 64),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords(pack.name), style: textTheme.titleMedium?.copyWith(fontWeight: AppFont.bold)),
                Text(
                  keepWords([pack.status.label, if (!isWaiting) '${pack.receivedCount}명이 받았어요'].join(' · ')),
                  style: textTheme.bodyMedium,
                ),
                if (pack.rejectReason case final reason?)
                  Text(
                    keepWords('이유: $reason'),
                    style: textTheme.bodyMedium?.copyWith(color: context.colors.fgCritical),
                  ),
                Wrap(
                  spacing: AppSpace.s20,
                  children: [
                    if (isOpen) AppLinkButton(label: '보기', onPressed: () => context.push('/emoticons/${pack.id}')),
                    if (isWaiting)
                      AppLinkButton(
                        label: '고치기',
                        onPressed: () => context.push('/emoticons/applications/${pack.id}/edit'),
                      ),
                    if (isOpen || isWaiting) AppLinkButton(label: isOpen ? '내리기' : '신청 지우기', onPressed: onTakeDown),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
