import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/story.dart';
import '../providers/feed_data_providers.dart';
import 'story_ring.dart';

/// 내 스토리 아래의 "12명이 봤어요". 누르면 본 사람이 나온다. [onOpen]은 창이 열린 동안 시간을 멈춘다.
class StoryViewersButton extends ConsumerWidget {
  const StoryViewersButton({super.key, required this.storyId, required this.isOfficial, required this.onOpen});

  static const _face = 32.0;
  static const _maxFaces = 3;

  final String storyId;

  /// 내가 맡은 단체의 스토리인지.
  final bool isOfficial;
  final Future<void> Function(Future<void> Function() open) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(storyViewersProvider(storyId));
    final viewers = async.value;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.onSolid);
    if (viewers == null || viewers.isEmpty) {
      final text = viewers != null
          ? '누가 봤는지 여기에 나와요'
          : async.hasError && !async.isLoading
          ? '본 사람 다시 불러오기'
          : '';
      return Align(
        alignment: Alignment.centerLeft,
        child: viewers == null
            ? TextButton(
                onPressed: () => ref.invalidate(storyViewersProvider(storyId)),
                child: Text(text, style: style),
              )
            : Text(text, style: style),
      );
    }
    final faces = viewers.take(_maxFaces).toList();
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () =>
            onOpen(() => showAppBottomSheet<void>(context, builder: (_) => _Viewers(viewers, isOfficial: isOfficial))),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 48)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s10,
          children: [
            SizedBox(
              width: _face + (faces.length - 1) * _face * .6,
              height: _face,
              child: Stack(
                children: [
                  for (final (index, viewer) in faces.indexed)
                    Positioned(
                      left: index * _face * .6,
                      child: StoryRing(viewer.member.avatar, size: _face),
                    ),
                ],
              ),
            ),
            Text('${viewers.length}명이 봤어요', style: style),
          ],
        ),
      ),
    );
  }
}

class _Viewers extends StatelessWidget {
  const _Viewers(this.viewers, {required this.isOfficial});

  final List<StoryViewer> viewers;
  final bool isOfficial;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.bodyMedium?.copyWith(color: colors.fgSubtle);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('${viewers.length}명이 봤어요', style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
          ),
          Text(isOfficial ? '본 사람은 운영자에게만 보여요.' : '본 사람은 나만 볼 수 있어요.', style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s8),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: viewers.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, index) {
                final (:member, :viewedAt) = viewers[index];
                return MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
                    child: Row(
                      spacing: AppSpace.s12,
                      children: [
                        AvatarImage(member.avatar, size: 40),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(member.name, style: textTheme.bodyLarge),
                              if (member.major case final major?) Text(major, style: small),
                            ],
                          ),
                        ),
                        Text(ago(viewedAt), style: small),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
