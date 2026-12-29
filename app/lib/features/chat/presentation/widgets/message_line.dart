import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../emoticon/presentation/widgets/emoticon_image.dart';
import '../../../game/presentation/game_labels.dart' show roomPath;
import '../../../game/presentation/widgets/game_card.dart';
import '../../../quiz/presentation/quiz_labels.dart' show quizRoomPath;
import '../../../quiz/presentation/widgets/quiz_card.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../chat_providers.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import '../providers/chat_room_provider.dart';
import 'bubble_shape.dart';
import 'chat_face.dart';
import 'chat_menu.dart';
import 'message_quote.dart';
import 'shared_card.dart';
import 'swipe_to_reply.dart';
import '../chat_icons.dart';

const documentPath = 'M7 3.5h7l4.5 4.5V20.5H7ZM14 3.5V8h4.5M10 12.5h5.5M10 16h5.5';

/// 대화의 한 줄. 앞뒤 메시지에 따라 날짜, 이름, 시각을 붙인다.
class MessageLine extends StatelessWidget {
  const MessageLine({
    super.key,
    required this.message,
    required this.before,
    required this.after,
    required this.room,
    required this.badge,
    required this.unread,
    required this.onHold,
    required this.onReply,
    required this.onGo,
    required this.reactions,
    required this.onProfile,
    this.found,
  });

  final ChatMessage message;
  final ChatMessage? before;
  final ChatMessage? after;
  final ChatRoom room;

  /// 이름 옆의 글쓴이, 운영진 표시.
  final String? badge;

  /// 아직 읽지 않은 사람 수.
  final int unread;

  /// 길게 눌렀다. 누른 줄의 자리를 준다.
  final ValueChanged<Rect> onHold;

  /// 더 보낼 수 없는 방이면 null이다.
  final VoidCallback? onReply;

  /// 답장한 메시지로 옮겨 간다.
  final ValueChanged<ChatReply> onGo;

  /// 말풍선 아래에 달린 공감. 메시지와 따로 읽고 누른다.
  final Widget reactions;

  /// 1:1 방에서 상대의 프로필을 연다. 이름을 가린 방이면 null이다.
  final VoidCallback? onProfile;

  /// 답장에서 옮겨 온 메시지면 그 자리를 찾는 값이다. 옮겨 올 때마다 새것이라 다시 짚어 준다.
  final GlobalKey? found;

  /// 내가 보냈다.
  bool get _mine => message.senderId == room.myParticipantId;

  @override
  Widget build(BuildContext context) {
    final before = this.before, after = this.after;
    final isNewDay = before == null || chatDayText(before.createdAt) != chatDayText(message.createdAt);
    final starts = isNewDay || !_isJoined(before, message);
    final isTimed = after == null || !_isJoined(message, after);
    final line = message.isNote
        ? MessageNote(noteText(room, message))
        : _found(_message(context, starts: starts, isTimed: isTimed));
    return isNewDay
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [MessageNote(chatDayText(message.createdAt)), line],
          )
        : line;
  }

  Widget _message(BuildContext context, {required bool starts, required bool isTimed}) {
    final ChatMessage(:reply, :story, :emoticon, :game, :quiz) = message;
    final go = reply?.id == null ? null : () => onGo(reply!);
    void openStory() => context.push('/community/stories/${story!.memberId}?story=${story.id}');
    final packId = emoticon?.packId;
    void openEmoticon() => context.push('/emoticons/$packId');
    void openGame() => openLink(context, roomPath(game!.roomId));
    void openQuiz() => openLink(context, quizRoomPath(quiz!.roomId));
    final profile = _mine || !starts ? null : onProfile;
    // 화면 낭독기가 메시지를 읽는 자리에서 길게 누를 수 있게 하나로 묶는다. 안에서 누르는 것은 동작으로 고른다
    final line = MergeSemantics(
      key: found,
      child: Semantics(
        label: _mine
            ? '내가 보낸 메시지'
            : starts
            ? null
            : shortName(message.sender),
        customSemanticsActions: {
          const CustomSemanticsAction(label: '답장하기'): ?onReply,
          const CustomSemanticsAction(label: '원래 메시지로 가기'): ?go,
          if (story?.id != null) const CustomSemanticsAction(label: '스토리 보기'): openStory,
          if (packId != null) const CustomSemanticsAction(label: '이모티콘 보기'): openEmoticon,
          if (game != null && game.number == null) const CustomSemanticsAction(label: '미니게임 방에 들어가기'): openGame,
          if (quiz != null && quiz.round == null) const CustomSemanticsAction(label: '퀴즈 방에 들어가기'): openQuiz,
          const CustomSemanticsAction(label: '프로필 보기'): ?profile,
        },
        child: HoldSpot(
          onHold: onHold,
          child: _Bubbles(
            message: message,
            room: room,
            mine: _mine,
            badge: badge,
            unread: unread,
            starts: starts,
            isTimed: isTimed,
            onGo: go,
            onStory: openStory,
            onEmoticon: openEmoticon,
            onGame: openGame,
            onQuiz: openQuiz,
            onProfile: profile,
          ),
        ),
      ),
    );
    return SwipeToReply(
      onReply: onReply,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [line, reactions]),
    );
  }

  Widget _found(Widget line) => found == null ? line : _Found(key: ValueKey(found), child: line);

  /// 한 사람이 같은 분에 이어서 한 말인지. 분이 바뀌면 얼굴과 이름이 다시 나온다.
  static bool _isJoined(ChatMessage a, ChatMessage b) =>
      !a.isNote &&
      !b.isNote &&
      a.senderId == b.senderId &&
      a.sender == b.sender &&
      seoulTime(a.createdAt) == seoulTime(b.createdAt);
}

/// 답장에서 옮겨 온 메시지를 잠깐 색으로 짚어 준다.
class _Found extends StatelessWidget {
  const _Found({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.bgBrandWeak;
    return TweenAnimationBuilder(
      tween: ColorTween(begin: color, end: color.withValues(alpha: 0)),
      duration: AppMotion.highlight,
      // 머물다가 끝에서 사라진다. 동작 줄이기를 켜면 흐려지지 않고 바로 지워진다
      curve: AppMotion.of(context, AppMotion.highlight) == Duration.zero ? const Threshold(1) : const Interval(.6, 1),
      builder: (_, color, child) => ColoredBox(color: color!, child: child),
      child: child,
    );
  }
}

/// 날짜와 들어오고 나간 안내. 가운데의 알약에 작게 적는다.
class MessageNote extends StatelessWidget {
  const MessageNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(ChatSize.side, ChatSize.startGap, ChatSize.side, 0),
    child: Center(
      child: Container(
        padding: ChatSize.pillPadding,
        decoration: BoxDecoration(
          color: context.colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(ChatSize.pillRadius),
        ),
        child: Text(
          keepWords(text),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(fontSize: ChatSize.pillFont, height: 16 / 11, color: context.colors.fgMuted),
        ),
      ),
    ),
  );
}

class _Bubbles extends StatelessWidget {
  const _Bubbles({
    required this.message,
    required this.room,
    required this.mine,
    required this.badge,
    required this.unread,
    required this.starts,
    required this.isTimed,
    required this.onGo,
    required this.onStory,
    required this.onEmoticon,
    required this.onGame,
    required this.onQuiz,
    required this.onProfile,
  });

  final ChatMessage message;
  final ChatRoom room;
  final bool mine;
  final String? badge;
  final int unread;
  final bool starts;
  final bool isTimed;
  final VoidCallback? onGo;
  final VoidCallback onStory;
  final VoidCallback onEmoticon;
  final VoidCallback onGame;
  final VoidCallback onQuiz;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final quote = switch (message.reply) {
      final reply? => _BubbleQuote(reply: reply, room: room, onGo: onGo),
      null => null,
    };
    final small = textTheme.labelSmall?.copyWith(fontSize: ChatSize.meta, height: 1.25, color: context.colors.fgSubtle);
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
              if (isTimed) Text(chatClockText(message.createdAt), style: small),
            ],
          )
        : null;
    final photos = message.photos.isEmpty
        ? null
        : _PhotoGrid([for (final photo in message.photos) _Photo(message: message, photo: photo)]);
    // 미니게임, 퀴즈, 보낸 게시물은 카드로 보인다. text에는 같은 내용이 글로 있다
    final text = message.game == null && message.quiz == null && message.shared == null ? message.text : '';
    final parts = [
      if (message.story case final story?) StoryReply(story: story, mine: mine, onTap: onStory),
      if (text.isEmpty && quote != null) MessageBubble('', mine: mine, quote: quote),
      if (message.game case final game?) GameCard(game, onEnter: onGame),
      if (message.quiz case final quiz?) QuizCard(quiz, onEnter: onQuiz),
      if (message.shared case final shared?) SharedCard(shared, mine: mine),
      if (message.emoticon case final emoticon?) _Emoticon(emoticon, onTap: onEmoticon),
      ?photos,
      // 꼬리는 처음 한 말이 글일 때만 붙는다
      if (text.isNotEmpty) MessageBubble(text, mine: mine, quote: quote, hasTail: starts && message.photos.isEmpty),
      for (final document in message.documents) _Document(message: message, document: document),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(ChatSize.side, starts ? ChatSize.startGap : ChatSize.joinedGap, ChatSize.side, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ChatSize.faceGap,
        children: [
          if (!mine)
            SizedBox(
              width: ChatSize.face,
              child: starts
                  ? GestureDetector(
                      excludeFromSemantics: true,
                      onTap: onProfile,
                      child: SenderFace(name: message.sender, avatar: message.avatar, size: ChatSize.face),
                    )
                  : null,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              spacing: ChatSize.nameGap,
              children: [
                if (!mine && starts)
                  Text.rich(
                    TextSpan(
                      text: senderName(room, message.sender),
                      children: [
                        if (badge != null)
                          TextSpan(
                            text: '  $badge',
                            style: TextStyle(fontWeight: AppFont.bold, color: context.colors.fgBrand),
                          ),
                      ],
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: ChatSize.name,
                      height: ChatSize.nameLine,
                      color: context.colors.fgMuted,
                    ),
                  ),
                Column(
                  crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  spacing: ChatSize.joinedGap,
                  children: [
                    // 안 읽은 수와 시각은 마지막 것에만 붙인다
                    for (final (index, part) in parts.indexed)
                      _WithSide(part, side: index == parts.length - 1 ? side : null, mine: mine),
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
    spacing: ChatSize.metaGap,
    children: [
      if (mine) ?side,
      Flexible(child: child),
      if (!mine) ?side,
    ],
  );
}

/// 말풍선 안의 원래 메시지. 누르면 그 자리로 간다.
class _BubbleQuote extends StatelessWidget {
  const _BubbleQuote({required this.reply, required this.room, required this.onGo});

  final ChatReply reply;
  final ChatRoom room;
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: onGo,
    child: MessageQuote(reply: reply, room: room, color: DefaultTextStyle.of(context).style.color),
  );
}

/// 글 말풍선. 주소는 눌러서 열 수 있다. [quote]는 답장한 메시지이고, 사진이나 파일로 한 답장이면 글이 비어 있다.
class MessageBubble extends StatefulWidget {
  // 목록에서 자리가 밀려도 다른 글의 링크를 물려받지 않게 글로 구별한다
  MessageBubble(this.text, {required this.mine, this.quote, this.hasTail = false, this.failed = false})
    : super(key: ValueKey(text));

  final String text;
  final bool mine;
  final Widget? quote;
  final bool hasTail;
  final bool failed;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  late final _parts = [
    for (final (:text, :isUrl) in splitUrls(widget.text))
      (text: text, tap: isUrl ? (TapGestureRecognizer()..onTap = () => _open(text)) : null),
  ];

  void _open(String url) => openLink(context, url);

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
    final text = Text.rich(
      TextSpan(
        children: [
          for (final (:text, :tap) in _parts)
            tap == null
                ? TextSpan(text: text)
                : TextSpan(
                    text: text,
                    recognizer: tap,
                    style: TextStyle(decoration: TextDecoration.underline, decorationColor: color),
                  ),
        ],
      ),
    );
    final quote = widget.quote;
    final bubble = Padding(
      padding: ChatSize.bubblePadding,
      child: DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: ChatSize.bubbleFont,
          height: ChatSize.bubbleLine,
          fontWeight: AppFont.regular,
          color: color,
        ),
        child: quote == null
            ? text
            : widget.text.isEmpty
            ? quote
            // 가운데 선이 말풍선의 너비만큼 이어지게 한다
            : IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    quote,
                    const SizedBox(height: AppSpace.s14),
                    Divider(color: color.withValues(alpha: .24)),
                    const SizedBox(height: AppSpace.s10),
                    text,
                  ],
                ),
              ),
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: ChatSize.bubbleLeast,
        maxWidth: MediaQuery.sizeOf(context).width * ChatSize.bubbleMost,
      ),
      child: CustomPaint(
        painter: BubbleShape(
          color: failed ? colors.bgBrandWeak : (mine ? colors.fgBrand : colors.bgNeutralWeak),
          mine: mine,
          hasTail: widget.hasTail,
        ),
        child: bubble,
      ),
    );
  }
}

/// 받은 문서. 누르면 받아서 저장할 곳을 고른다.
class _Document extends ConsumerStatefulWidget {
  const _Document({required this.message, required this.document});

  final ChatMessage message;
  final ChatDocument document;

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
    onTap: _busy ? null : _save,
  );
}

class _DocumentFrame extends StatelessWidget {
  const _DocumentFrame({required this.name, required this.detail, this.onTap});

  final String name;
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(ChatSize.bubbleRadius);
    return SizedBox(
      width: ChatSize.document,
      child: Material(
        color: context.colors.bgNeutralWeak,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s12),
            child: Row(
              spacing: AppSpace.s10,
              children: [
                const LineIcon(documentPath),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s14, height: 1.3),
                      ),
                      Text(keepWords(detail), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 사진 묶음. 여러 장이면 한 칸에 격자로 붙인다: 2장과 3장은 한 줄, 4장은 둘씩, 5장은 위 두 장과 아래 세 장이다.
class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid(this.photos);

  final List<Widget> photos;

  @override
  Widget build(BuildContext context) {
    final first = photos.length > 3 ? 2 : photos.length;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: ChatSize.photo),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ChatSize.bubbleRadius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: ChatSize.photoGap,
          children: [
            for (final row in [photos.take(first), photos.skip(first)])
              if (row.isNotEmpty)
                Row(
                  spacing: ChatSize.photoGap,
                  children: [for (final photo in row) Expanded(child: AspectRatio(aspectRatio: 1, child: photo))],
                ),
          ],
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
  cacheWidth: (ChatSize.photo * MediaQuery.devicePixelRatioOf(context)).round(),
  gaplessPlayback: true,
  excludeFromSemantics: true,
  errorBuilder: (_, _, _) => const SizedBox.shrink(),
);

class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(color: context.colors.bgNeutralWeak, child: child);
}

/// 말풍선 없이 크게 보이는 이모티콘. 누르면 그 묶음이 열린다.
class _Emoticon extends StatelessWidget {
  const _Emoticon(this.emoticon, {required this.onTap});

  final SentEmoticon emoticon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = emoticon.url;
    if (url != null) {
      return GestureDetector(
        excludeFromSemantics: true, // 메시지 하나로 묶어 읽으므로 동작은 메시지에 둔다
        onTap: onTap,
        child: EmoticonImage(url, size: emoticonMessageSize, label: '${emoticon.name} 이모티콘'),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.strokeWeak),
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
      child: Text(keepWords('지금은 볼 수 없는 이모티콘이에요'), style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

/// 보내는 중이거나 보내지 못한 내 메시지.
class OutgoingLine extends StatelessWidget {
  const OutgoingLine({
    super.key,
    required this.message,
    required this.room,
    required this.onGo,
    required this.onResend,
    required this.onDiscard,
  });

  final OutgoingMessage message;
  final ChatRoom room;
  final ValueChanged<ChatReply> onGo;
  final VoidCallback onResend;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final OutgoingMessage(:content, :photos, :documents, :reply, :emoticon, :failed) = message;
    final quote = reply == null ? null : _BubbleQuote(reply: reply, room: room, onGo: () => onGo(reply));
    return Padding(
      padding: const EdgeInsets.fromLTRB(ChatSize.side, ChatSize.startGap, ChatSize.side, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: ChatSize.joinedGap,
        children: [
          Semantics(
            label: failed ? null : '보내고 있어요',
            child: Opacity(
              opacity: failed ? 1 : .6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: ChatSize.joinedGap,
                children: [
                  if (content.isEmpty && quote != null) MessageBubble('', mine: true, quote: quote, failed: failed),
                  if (emoticon != null)
                    EmoticonImage(emoticon.url, size: emoticonMessageSize, label: '${emoticon.name} 이모티콘'),
                  if (photos.isNotEmpty)
                    _PhotoGrid([for (final photo in photos) _PhotoFrame(child: _image(context, photo.bytes))]),
                  if (content.isNotEmpty)
                    MessageBubble(content, mine: true, quote: quote, hasTail: true, failed: failed),
                  for (final document in documents)
                    _DocumentFrame(name: document.name, detail: sizeLabel(document.bytes.length)),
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
        LineIcon(alertPath, size: 16, color: colors.fgCritical),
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
