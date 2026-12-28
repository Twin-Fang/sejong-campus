import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../feed/presentation/widgets/feed_photo.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../domain/entities/chat.dart';
import '../chat_sizes.dart';
import 'chat_face.dart';

const _storyWidth = 144.0;
const _face = 24.0;

/// 채팅으로 보낸 피드의 글이나 스토리. 누르면 열리고, 볼 수 없으면 까닭만 보인다.
class SharedCard extends StatelessWidget {
  const SharedCard(this.shared, {super.key, required this.mine});

  final ChatShared shared;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final ChatShared(:isStory, :id, :memberId, :name, :photo, :content) = shared;
    if (id == null || name == null || photo == null) return _gone(context);
    final style = _style(context), radius = BorderRadius.circular(ChatSize.bubbleRadius);
    Widget link(String label, String path, Widget child) => Semantics(
      label: label,
      child: GestureDetector(
        onTap: () => context.push(path),
        child: ExcludeSemantics(
          child: ClipRRect(borderRadius: radius, child: child),
        ),
      ),
    );
    if (isStory) {
      return Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        spacing: AppSpace.s6,
        children: [
          Text(
            '스토리를 보냈어요',
            style: style.copyWith(fontSize: AppFont.s12, color: context.colors.fgMuted),
          ),
          link(
            '$name의 스토리 보기',
            '/community/stories/$memberId?story=$id',
            SizedBox(
              width: _storyWidth,
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FeedPhoto(photo, label: '', small: true),
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(AppSpace.s8, AppSpace.s8, AppSpace.s8, AppSpace.s24),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x80000000), Color(0x00000000)],
                          ),
                        ),
                        child: _by(name, style.copyWith(color: AppColors.onSolid)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return link(
      '$name의 게시물 보기. ${content ?? ''}',
      '/community/feed/$id',
      Container(
        width: ChatSize.photo,
        color: context.colors.bgNeutralWeak,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10),
              child: _by(name, style),
            ),
            AspectRatio(
              aspectRatio: 4 / 5,
              child: FeedPhoto(photo, label: '', small: true),
            ),
            if (content != null && content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10),
                child: Text.rich(
                  TextSpan(
                    text: '$name ',
                    style: const TextStyle(fontWeight: AppFont.semibold),
                    children: [
                      TextSpan(
                        text: keepWords(content),
                        style: const TextStyle(fontWeight: AppFont.regular),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
          ],
        ),
      ),
    );
  }

  TextStyle _style(BuildContext context) =>
      TextStyle(fontSize: AppFont.s13, height: 18 / 13, fontWeight: AppFont.regular, color: context.colors.fgNeutral);

  /// 올린 학생이나 단체의 얼굴과 이름.
  Widget _by(String name, TextStyle style) => Row(
    spacing: AppSpace.s8,
    children: [
      if (shared.isOfficial)
        OfficialLogo(name: name, url: shared.logoUrl, size: _face)
      else
        ChatPortrait(shared.avatar, size: _face),
      Expanded(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(fontWeight: AppFont.semibold),
        ),
      ),
    ],
  );

  Widget _gone(BuildContext context) {
    final style = _style(context);
    return Container(
      width: ChatSize.photo,
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: BoxDecoration(
        color: context.colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(ChatSize.bubbleRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('볼 수 없는 ${shared.isStory ? '스토리예요' : '게시물이에요'}', style: style.copyWith(fontWeight: AppFont.semibold)),
          Text(
            keepWords(shared.isStory ? '스토리는 24시간 동안만 보여요.' : '지웠거나 일부 학생에게만 보이는 글이에요.'),
            style: style.copyWith(color: context.colors.fgMuted),
          ),
        ],
      ),
    );
  }
}
