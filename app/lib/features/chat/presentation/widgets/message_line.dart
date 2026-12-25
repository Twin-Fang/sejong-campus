import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../chat_providers.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../providers/chat_room_provider.dart';

const _alertPath = 'M12 4.5 20.5 19h-17ZM12 10.5v3.5M12 16.6v.1';
const documentPath = 'M7 3.500h7l4.500 4.500V20.500H7ZM14 3.500V8h4.500M10 12.500h5.500M10 16h5.500';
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
    required this.unread,
    required this.onHold,
  });

  final ChatMessage message;
  final ChatMessage? before;
  final ChatMessage? after;

  /// 내가 보냈다.
  final bool mine;
  final bool isGroup;

  /// 이름 옆의 글쓴이, 운영진 표시.
  final String? badge;

  /// 아직 읽지 않은 사람 수.
  final int unread;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context) {
    final before = this.before, after = this.after;
    final isNewDay = before == null || chatDayText(before.createdAt) != chatDayText(message.createdAt);
    final starts = isNewDay || !_isJoined(before, message);
    final isTimed =
        after == null || !_isJoined(message, after) || clockText(message.createdAt) != clockText(after.createdAt);
    final line = message.isNote
        ? _Note(message.content)
        // 화면 낭독기가 메시지를 읽는 자리에서 길게 누를 수 있게 하나로 묶는다
        : MergeSemantics(
            child: GestureDetector(
              onLongPress: () {
                AppHaptics.select();
                onHold();
              },
              child: _Bubbles(
                message: message,
                mine: mine,
                isGroup: isGroup,
                badge: badge,
                unread: unread,
                starts: starts,
                isTimed: isTimed,
              ),
            ),
          );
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
    required this.unread,
    required this.starts,
    required this.isTimed,
  });

  final ChatMessage message;
  final bool mine;
  final bool isGroup;
  final String? badge;
  final int unread;
  final bool starts;
  final bool isTimed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasFace = isGroup && !mine;
    final small = textTheme.labelSmall?.copyWith(fontSize: AppFont.s12, color: context.colors.fgSubtle);
    final side = unread > 0 || isTimed
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (unread > 0)
                Text(
                  '$unread',
                  semanticsLabel: '$unread명이 아직 안 읽었어요',
                  style: small?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
                ),
              if (isTimed) Text(clockText(message.createdAt), style: small),
            ],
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
    final parts = [
      ?photos,
      if (message.text.isNotEmpty) _Bubble(message.text, mine: mine),
      for (final document in message.documents) _Document(message: message, document: document, mine: mine),
    ];
    return Padding(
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
                // 안 읽은 수와 시각은 마지막 것에만 붙인다
                for (final (index, part) in parts.indexed)
                  _WithSide(part, side: index == parts.length - 1 ? side : null, mine: mine),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 말풍선 옆의 안 읽은 수와 시각. 내 말은 왼쪽에, 남의 말은 오른쪽에 적는다.
class _WithSide extends StatelessWidget {
  const _WithSide(this.child, {required this.side, required this.mine});

  final Widget child;
  final Widget? side;
  final bool mine;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpace.s6,
    children: [
      if (mine) ?side,
      Flexible(child: child),
      if (!mine) ?side,
    ],
  );
}

/// 보낸 쪽의 아래 모서리만 뾰족하다.
BorderRadius _bubbleShape({required bool mine}) {
  const round = Radius.circular(AppRadius.bubble), tail = Radius.circular(AppRadius.r2);
  return BorderRadius.only(
    topLeft: round,
    topRight: round,
    bottomLeft: mine ? round : tail,
    bottomRight: mine ? tail : round,
  );
}

/// 글 말풍선. 우리 약속의 초대 링크만 눌러서 열 수 있다.
class _Bubble extends StatefulWidget {
  // 목록에서 자리가 밀려도 다른 글의 링크를 물려받지 않게 글로 구별한다
  _Bubble(this.text, {required this.mine, this.failed = false}) : super(key: ValueKey(text));

  final String text;
  final bool mine;
  final bool failed;

  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  late final _parts = [
    for (final (:text, :path) in splitMeetInvites(widget.text))
      (text: text, tap: path == null ? null : (TapGestureRecognizer()..onTap = () => _open(path))),
  ];

  void _open(String path) => openLink(context, path);

  @override
  void dispose() {
    for (final part in _parts) {
      part.tap?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failed = widget.failed, mine = widget.mine;
    final color = mine && !failed ? AppColors.onSolid : colors.fgNeutral;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
      decoration: BoxDecoration(
        color: failed ? colors.bgBrandWeak : (mine ? colors.fgBrand : colors.bgNeutralWeak),
        borderRadius: _bubbleShape(mine: mine),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            for (final (:text, :tap) in _parts)
              tap == null
                  ? TextSpan(text: keepWords(text))
                  : TextSpan(
                      text: text,
                      recognizer: tap,
                      style: TextStyle(decoration: TextDecoration.underline, decorationColor: color),
                    ),
          ],
        ),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular, color: color),
      ),
    );
  }
}

/// 받은 문서. 누르면 받아서 저장할 곳을 고른다.
class _Document extends ConsumerStatefulWidget {
  const _Document({required this.message, required this.document, required this.mine});

  final ChatMessage message;
  final ChatDocument document;
  final bool mine;

  @override
  ConsumerState<_Document> createState() => _DocumentState();
}

class _DocumentState extends ConsumerState<_Document> {
  bool _busy = false;

  Future<void> _save() async {
    final document = widget.document;
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(chatRepositoryProvider).getFile(widget.message, document.id);
      if (mounted) await saveFile(context, (name: document.name, contentType: document.contentType, bytes: bytes));
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => _DocumentFrame(
    name: widget.document.name,
    detail: _busy ? '받고 있어요' : '${sizeLabel(widget.document.sizeBytes)} · 눌러서 받기',
    mine: widget.mine,
    onTap: _busy ? null : _save,
  );
}

class _DocumentFrame extends StatelessWidget {
  const _DocumentFrame({required this.name, required this.detail, required this.mine, this.onTap});

  final String name;
  final String detail;
  final bool mine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final shape = _bubbleShape(mine: mine);
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: shape,
        side: BorderSide(color: context.colors.strokeWeak),
      ),
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.s10,
            children: [
              const LineIcon(documentPath),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 3, overflow: TextOverflow.ellipsis, style: textTheme.bodyLarge),
                    Text(keepWords(detail), style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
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
    final OutgoingMessage(:content, :photos, :documents, :failed) = message;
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
                  for (final document in documents)
                    _DocumentFrame(name: document.name, detail: sizeLabel(document.bytes.length), mine: true),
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
