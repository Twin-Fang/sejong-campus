import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_tone.dart';
import '../providers/upload_provider.dart';
import 'photo_thumb.dart';

/// 올리고 있는 피드와, 올리지 못한 피드나 스토리. 올리고 있는 내 스토리는 내 스토리의 줄로 보인다.
class UploadBanner extends ConsumerWidget {
  const UploadBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      for (final story in const [true, false])
        if (ref.watch(uploadProvider(story)) case final upload?
            when !story || upload.error != null || upload.draft.account != null)
          _Banner(
            upload,
            onRetry: upload.isLost
                ? ref.read(uploadProvider(story).notifier).retryAsMe
                : ref.read(uploadProvider(story).notifier).retry,
            onCancel: () => _cancel(context, ref, story),
          ),
    ],
  );

  Future<void> _cancel(BuildContext context, WidgetRef ref, bool story) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '올리지 않고 그만둘까요?',
      message: '고른 사진과 적은 글이 사라져요.',
      confirmLabel: '그만두기',
    );
    if (confirmed) ref.read(uploadProvider(story).notifier).cancel();
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.upload, {required this.onRetry, required this.onCancel});

  static const _size = 48.0;

  final Upload upload;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (:photos, content: _, :ratio, audience: _, :account, stickers: _) = upload.draft;
    final name = ratio == null ? '스토리' : '사진';
    final error = upload.error;
    final thumb = PhotoThumb(photos.first, ratio: ratio ?? FeedRatio.square, size: _size, radius: 6);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s12, AppSpace.s12, 0),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Row(
          crossAxisAlignment: error == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            thumb,
            Expanded(
              child: error == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s10,
                      children: [
                        Text('$name ${photos.length}장을 올리고 있어요', style: textTheme.bodyLarge),
                        TweenAnimationBuilder(
                          tween: Tween(end: upload.progress),
                          duration: AppMotion.of(context, AppMotion.slow),
                          builder: (_, value, _) => LinearProgressIndicator(
                            value: value,
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(AppRadius.r1),
                            color: FeedTone.go,
                            backgroundColor: colors.bgNeutralWeak,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          keepWords(
                            upload.isLost
                                ? '${account!.name} 이름으로 올릴 수 없어요'
                                : '$name${ratio == null ? '를' : '을'} 올리지 못했어요',
                          ),
                          style: textTheme.bodyLarge,
                        ),
                        Text(keepWords('${errorMessageOf(error)} 사진과 글은 그대로 있어요.'), style: textTheme.bodyMedium),
                        const SizedBox(height: AppSpace.s10),
                        Wrap(
                          spacing: AppSpace.s8,
                          runSpacing: AppSpace.s8,
                          children: [
                            AppButton(
                              label: upload.isLost ? '내 이름으로 올리기' : '다시 올리기',
                              compact: true,
                              onPressed: onRetry,
                            ),
                            AppButton(label: '그만두기', compact: true, neutral: true, onPressed: onCancel),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
