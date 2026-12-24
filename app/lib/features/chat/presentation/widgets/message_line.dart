import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../providers/chat_room_provider.dart';

const _alertPath = 'M12 4.5 20.5 19h-17ZM12 10.5v3.5M12 16.6v.1';
const _faceSize = 36.0;
const _photoSize = 148.0;

/// 대화의 한 줄. 앞뒤 메시지에 따라 날짜, 이름, 시각을 붙인다.
class MessageLine extends StatelessWidget {
  const MessageLine({
    super.key,
    required this.message,
    required this.before,
    required this.after,
    required this.mine,
    required this.isGroup,
    required this.badge,
  });

  final ChatMessage message;
  final ChatMessage? before;
  final ChatMessage? after;

  /// 내가 보냈다.
  final bool mine;
  final bool isGroup;

  /// 이름 옆의 글쓴이, 운영진 표시.
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final before = this.before, after = this.after;
    final isNewDay = before == null || chatDayText(before.createdAt) != chatDayText(message.createdAt);
    final starts = isNewDay || !_isJoined(before, message);
    final isTimed =
        after == null || !_isJoined(message, after) || clockText(message.createdAt) != clockText(after.createdAt);
    final line = message.isNote
        ? _Note(message.content)
        : _Bubbles(message: message, mine: mine, isGroup: isGroup, badge: badge, starts: starts, isTimed: isTimed);
    return isNewDay
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_Note(chatDayText(message.createdAt), isDay: true), line],
          )
        : line;
  }

  /// 한 사람이 같은 날 이어서 한 말인지.
  static bool _isJoined(ChatMessage a, ChatMessage b) =>
      !a.isNote &&
      !b.isNote &&
      a.senderId == b.senderId &&
      a.sender == b.sender &&
      chatDayText(a.createdAt) == chatDayText(b.createdAt);
}

/// 날짜와 들어오고 나간 안내. 가운데에 작게 적는다.
class _Note extends StatelessWidget {
  const _Note(this.text, {this.isDay = false});

  final String text;
  final bool isDay;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s10),
    child: Text(
      keepWords(text),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: isDay ? context.colors.fgSubtle : context.colors.fgMuted,
        fontWeight: isDay ? AppFont.semibold : null,
      ),
    ),
  );
}

class _Bubbles extends StatelessWidget {
  const _Bubbles({
    required this.message,
    required this.mine,
    required this.isGroup,
    required this.badge,
    required this.starts,
    required this.isTimed,
  });

  final ChatMessage message;
  final bool mine;
  final bool isGroup;
  final String? badge;
  final bool starts;
  final bool isTimed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasFace = isGroup && !mine;
    final time = isTimed
        ? Text(
            clockText(message.createdAt),
            style: textTheme.labelSmall?.copyWith(fontSize: AppFont.s12, color: context.colors.fgSubtle),
          )
        : null;
    final photos = message.photos.isEmpty
        ? null
        : Wrap(
            spacing: AppSpace.s4,
            runSpacing: AppSpace.s4,
            alignment: mine ? WrapAlignment.end : WrapAlignment.start,
            children: [for (final photo in message.photos) _Photo(message: message, photo: photo)],
          );
    final text = message.content.isEmpty ? null : _Bubble(message.content, mine: mine);
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.s20, starts ? AppSpace.s10 : AppSpace.s4, AppSpace.s20, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s8,
          children: [
            if (hasFace)
              SizedBox(
                width: _faceSize,
                child: starts ? AvatarImage(message.avatar, size: _faceSize) : null,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                spacing: AppSpace.s4,
                children: [
                  if (hasFace && starts)
                    Text.rich(
                      TextSpan(
                        text: message.sender,
                        children: [
                          if (badge != null)
                            TextSpan(
                              text: '  $badge',
                              style: TextStyle(fontWeight: AppFont.bold, color: context.colors.fgBrand),
                            ),
                        ],
                      ),
                      style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
                    ),
                  if (photos != null) _WithTime(photos, time: text == null ? time : null, mine: mine),
                  if (text != null) _WithTime(text, time: time, mine: mine),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 말풍선 옆의 시각. 내 말은 왼쪽에, 남의 말은 오른쪽에 적는다.
class _WithTime extends StatelessWidget {
  const _WithTime(this.child, {required this.time, required this.mine});

  final Widget child;
  final Widget? time;
  final bool mine;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpace.s6,
    children: [
      if (mine) ?time,
      Flexible(child: child),
      if (!mine) ?time,
    ],
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {required this.mine, this.failed = false});

  final String text;
  final bool mine;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const round = Radius.circular(AppRadius.bubble), tail = Radius.circular(AppRadius.r2);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
      decoration: BoxDecoration(
        color: failed ? colors.bgBrandWeak : (mine ? colors.fgBrand : colors.bgNeutralWeak),
        borderRadius: BorderRadius.only(
          topLeft: round,
          topRight: round,
          bottomLeft: mine ? round : tail,
          bottomRight: mine ? tail : round,
        ),
      ),
      child: Text(
        keepWords(text),
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(fontWeight: AppFont.regular, color: mine && !failed ? AppColors.onSolid : colors.fgNeutral),
      ),
    );
  }
}

/// 받은 사진. 받기 전에도 자리를 차지해 대화가 밀리지 않는다. 누르면 크게 본다.
class _Photo extends ConsumerWidget {
  const _Photo({required this.message, required this.photo});

  final ChatMessage message;
  final ChatPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = chatPhotoProvider((message: message, photoId: photo.id));
    final async = ref.watch(provider);
    final bytes = async.value;
    final hasFailed = async.hasError && !async.isLoading;
    return Semantics(
      button: true,
      label: hasFailed ? '사진 다시 불러오기' : '사진 크게 보기',
      child: GestureDetector(
        onTap: bytes != null
            ? () => showImageViewer(context, (name: photo.name, contentType: photo.contentType, bytes: bytes))
            : (hasFailed ? () => ref.invalidate(provider) : null),
        child: _PhotoFrame(
          child: bytes != null
              ? _image(context, bytes)
              : hasFailed
              ? Center(child: Text('다시 불러오기', style: Theme.of(context).textTheme.bodyMedium))
              : null,
        ),
      ),
    );
  }
}

Widget _image(BuildContext context, Uint8List bytes) => Image.memory(
  bytes,
  fit: BoxFit.cover,
  // 원본 크기로 풀면 대화에서 메모리를 많이 쓴다
  cacheWidth: (_photoSize * MediaQuery.devicePixelRatioOf(context)).round(),
  gaplessPlayback: true,
  excludeFromSemantics: true,
  errorBuilder: (_, _, _) => const SizedBox.shrink(),
);

class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.bubble),
    child: Container(width: _photoSize, height: _photoSize, color: context.colors.bgNeutralWeak, child: child),
  );
}

/// 보내는 중이거나 보내지 못한 내 메시지.
class OutgoingLine extends StatelessWidget {
  const OutgoingLine({super.key, required this.message, required this.onResend, required this.onDiscard});

  final OutgoingMessage message;
  final VoidCallback onResend;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final OutgoingMessage(:content, :photos, :failed) = message;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpace.s4,
        children: [
          Semantics(
            label: failed ? null : '보내고 있어요',
            child: Opacity(
              opacity: failed ? 1 : .6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.s4,
                children: [
                  if (photos.isNotEmpty)
                    Wrap(
                      spacing: AppSpace.s4,
                      runSpacing: AppSpace.s4,
                      alignment: WrapAlignment.end,
                      children: [for (final photo in photos) _PhotoFrame(child: _image(context, photo.bytes))],
                    ),
                  if (content.isNotEmpty) _Bubble(content, mine: true, failed: failed),
                ],
              ),
            ),
          ),
          if (failed) _failure(context),
        ],
      ),
    );
  }

  Widget _failure(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyMedium;
    Widget action(String label, VoidCallback onTap, Color color, FontWeight weight) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
      ),
      child: Text(
        label,
        style: style?.copyWith(color: color, fontWeight: weight),
      ),
    );
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.s4,
      children: [
        LineIcon(_alertPath, size: 16, color: colors.fgCritical),
        Semantics(
          liveRegion: true,
          child: Text('보내지 못했어요', style: style?.copyWith(color: colors.fgCritical)),
        ),
        action('다시 보내기', onResend, colors.fgNeutral, AppFont.bold),
        action('지우기', onDiscard, colors.fgMuted, AppFont.semibold),
      ],
    );
  }
}
