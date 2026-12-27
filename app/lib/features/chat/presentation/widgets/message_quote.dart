import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart';
import '../../../feed/presentation/widgets/feed_photo.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';

const _storyWidth = 84.0;
const _storyHeight = 132.0;

/// 답장 위에 붙는 원래 메시지: 누구에게 한 답장인지와 원래 말 한 줄.
class MessageQuote extends StatelessWidget {
  const MessageQuote({super.key, required this.reply, required this.room, this.color});

  final ChatReply reply;
  final ChatRoom room;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: ChatSize.quoteFont, height: ChatSize.quoteLine, color: color ?? context.colors.fgNeutral);
    final isVisible = reply.id != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isVisible ? '${replyName(room, reply)}에게 답장' : '답장', style: style?.copyWith(fontWeight: AppFont.bold)),
        Text(
          // 줄바꿈이 있으면 첫 줄만 보이고 뒤가 더 있는 줄 모른다
          isVisible ? reply.content!.replaceAll('\n', ' ') : '볼 수 없는 메시지예요',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ],
    );
  }
}

/// 스토리에 한 답장 위에 붙는 작은 사진. 누르면 [onTap]이 그 스토리를 연다.
class StoryReply extends ConsumerWidget {
  const StoryReply({super.key, required this.story, required this.mine, required this.onTap});

  final ChatStory story;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final photo = story.photo;
    final error = photo == null ? null : ref.watch(feedPhotoProvider(photo)).error;
    final isGone = photo == null || error is AppException && error.statusCode == 404;
    return Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      spacing: AppSpace.s6,
      children: [
        Text('스토리에 답장했어요', style: textTheme.labelSmall?.copyWith(color: colors.fgMuted)),
        if (isGone)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
            decoration: BoxDecoration(
              border: Border.all(color: colors.strokeWeak),
              borderRadius: BorderRadius.circular(AppRadius.r4),
            ),
            child: Text('사라진 스토리예요', style: textTheme.bodyMedium),
          )
        else
          GestureDetector(
            excludeFromSemantics: true, // 메시지 하나로 묶어 읽으므로 동작은 메시지에 둔다
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r4),
              child: SizedBox(
                width: _storyWidth,
                height: _storyHeight,
                child: FeedPhoto(photo, label: '', small: true),
              ),
            ),
          ),
      ],
    );
  }
}
