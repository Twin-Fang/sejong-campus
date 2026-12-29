import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_button.dart';
import '../../../../core/widgets/edge_swipe_back.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../emoticon/presentation/providers/recent_emoticons.dart';
import '../../chat_providers.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import '../providers/chat_room_provider.dart';
import '../providers/chat_rooms_provider.dart';
import '../widgets/chat_theme.dart';
import '../widgets/message_composer.dart';
import '../widgets/message_log.dart';
import '../widgets/message_menu.dart';
import '../widgets/pinned_notice.dart';
import '../widgets/room_menu.dart';
import '../widgets/round_button.dart';

const _viewingInterval = Duration(seconds: 20);

/// 방이 딸린 서비스가 채팅방에 더하는 것. 채팅은 어떤 서비스인지 모른다.
typedef ChatService = ({
  /// 채팅 목록의 주소. 지나온 화면이 없을 때 돌아갈 곳이다.
  String home,

  /// 대화 위에 붙는 글 요약. 없으면 머리줄의 이름 아래에 방의 이름표를 적는다.
  Widget Function(ChatRoom room)? top,

  /// 사람을 부르는 화면의 주소. 부를 수 없는 방이면 null이다.
  String? Function(ChatRoom room) invitePath,

  /// 약속을 만드는 화면의 주소. 만들 수 없는 방이면 null이다.
  String? Function(ChatRoom room)? meetPath,

  /// 나가면 어떻게 되는지 묻는 창에 적는 글. 스스로 나갈 수 없는 방이면 null이다.
  String? Function(WidgetRef ref, ChatRoom room) leaveMessage,

  /// 나간 뒤에 그 서비스가 할 일.
  void Function(WidgetRef ref, ChatRoom room)? onLeft,
});

/// 채팅방. 알림을 누르면 여는 화면이다. [serviceOf]는 방의 종류(kind)에 맞는 서비스를 준다.
class ChatRoomPage extends ConsumerWidget {
  const ChatRoomPage({super.key, required this.id, required this.serviceOf});

  final String id;
  final ChatService Function(String kind) serviceOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(chatRoomProvider(id).select((state) => state.detail));
    final room = detail?.room;
    final service = room == null ? null : serviceOf(room.kind);
    final peer = room?.peer == null ? null : splitName(room!.peer!);
    final profile = detail == null ? null : _profilePath(detail);
    final title = peer?.name ?? room?.title ?? '채팅';
    final about = peer?.about ?? (service?.top == null ? room?.label : null);
    return ChatTheme(
      child: _RoomScaffold(
        title: title,
        count: room == null || !room.isGroup || room.domain == ChatDomain.support ? null : room.memberCount,
        about: about,
        onProfile: profile == null ? null : () => context.push(profile),
        home: service?.home ?? '/',
        menu: detail == null
            ? null
            : RoomMenu(
                detail: detail,
                title: title,
                about: about,
                invitePath: service!.invitePath(detail.room),
                meetPath: service.meetPath?.call(detail.room),
                leaveMessage: () => service.leaveMessage(ref, detail.room),
                onLeft: () {
                  service.onLeft?.call(ref, detail.room);
                  context.canPop() ? context.pop() : context.go(service.home);
                },
              ),
        body: CommunityGate(
          failed: '채팅을 불러오지 못했어요',
          frame: (body) => SafeArea(top: false, child: body),
          builder: (_) => _Room(id: id, serviceOf: serviceOf),
        ),
      ),
    );
  }
}

/// 채팅방의 틀. 가운데에 이름과 인원, 오른쪽에 방 정보 단추가 있다. 지나온 화면이 없으면 뒤로 갈 때 [home]으로 간다.
class _RoomScaffold extends StatelessWidget {
  const _RoomScaffold({
    required this.title,
    required this.count,
    required this.about,
    required this.onProfile,
    required this.home,
    required this.menu,
    required this.body,
  });

  final String title;

  /// 단체 방에 있는 사람 수.
  final int? count;

  /// 이름 아래의 작은 글. 상대의 학번과 학과나 방의 이름표다.
  final String? about;

  /// 이름을 누르면 상대의 프로필을 연다.
  final VoidCallback? onProfile;
  final String home;
  final Widget? menu;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final canPop = context.canPop();
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(home);
      },
      child: EdgeSwipeBack(
        enabled: !canPop,
        child: Scaffold(
          appBar: AppBar(
            toolbarHeight: ChatSize.barHeight,
            centerTitle: true,
            // 대화를 올려도 머리줄은 그대로다. 듣고 있으면 새 메시지가 와서 자리를 옮길 때 그리는 중에 다시 그리려 한다
            notificationPredicate: (_) => false,
            leadingWidth: ChatSize.button + AppSpace.s16,
            leading: Align(
              alignment: Alignment.centerRight,
              child: IconButtonTheme(
                data: IconButtonThemeData(style: roundButtonStyle(context)),
                child: AppBackButton(onPressed: () => canPop ? context.pop() : context.go(home)),
              ),
            ),
            title: _title(context),
            actionsPadding: const EdgeInsets.only(right: AppSpace.s16),
            actions: [?menu],
          ),
          body: body,
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    // 머리줄의 높이가 정해져 있어 더 키우면 두 줄이 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: MergeSemantics(
        child: Semantics(
          hint: onProfile == null ? null : '프로필 보기',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onProfile,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: ChatSize.button),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpace.s6,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(fontSize: ChatSize.barTitle, height: 1.2),
                        ),
                      ),
                      if (count case final count?)
                        Text(
                          '$count',
                          semanticsLabel: '$count명',
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: ChatSize.barCount,
                            height: 1.2,
                            color: colors.fgSubtle,
                          ),
                        ),
                    ],
                  ),
                  if (about case final about?)
                    Text(
                      about,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(fontSize: ChatSize.barAbout, height: 1.15),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1:1 방의 상대.
ChatParticipant? _otherOf(ChatRoomDetail detail) =>
    detail.room.isGroup ? null : detail.participants.where((one) => one.id != detail.room.myParticipantId).firstOrNull;

/// 상대의 프로필 주소. 이름을 가린 방이거나 내가 차단했으면 null이다.
String? _profilePath(ChatRoomDetail detail) {
  final id = detail.room.peerMemberId;
  return id == null || (_otherOf(detail)?.blocked ?? false) ? null : '/members/$id';
}

class _Room extends ConsumerStatefulWidget {
  const _Room({required this.id, required this.serviceOf});

  final String id;
  final ChatService Function(String kind) serviceOf;

  @override
  ConsumerState<_Room> createState() => _RoomState();
}

class _RoomState extends ConsumerState<_Room> {
  late final _repository = ref.read(chatRepositoryProvider);
  late final _viewingRoom = ref.read(viewingRoomProvider.notifier);
  late final _lifecycle = AppLifecycleListener(
    onHide: () => _look(foreground: false),
    onShow: () => _look(foreground: true),
  );
  bool _isForeground = true;
  bool _isOnTop = false;
  Timer? _viewing;
  Future<void> _telling = Future.value();
  int _readSeq = 0;

  /// 답장할 메시지. 고를 때마다 새것이라 적는 칸이 다시 열린다.
  ChatReply? _reply;

  final _composer = GlobalKey<MessageComposerState>();

  bool get _isLooking => _isForeground && _isOnTop;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 다른 화면이 열리면 이 화면의 움직임이 멈춘다
    final onTop = TickerMode.valuesOf(context).enabled;
    if (onTop != _isOnTop) _look(onTop: onTop);
  }

  /// 앱이 앞에 있고 이 방이 맨 위일 때만 보고 있다고 알린다. 그동안 이 방의 푸시가 오지 않는다.
  void _look({bool? foreground, bool? onTop}) {
    final before = _isLooking;
    _isForeground = foreground ?? _isForeground;
    _isOnTop = onTop ?? _isOnTop;
    if (_isLooking == before) return;
    // 화면을 그리는 중에는 다른 화면이 지켜보는 값을 바꿀 수 없다
    Future.microtask(_isLooking ? _startViewing : _stopViewing);
  }

  void _startViewing() {
    if (!mounted || !_isLooking) return;
    _viewingRoom.enter(widget.id);
    _tell(viewing: true);
    _viewing?.cancel();
    _viewing = Timer.periodic(_viewingInterval, (_) => _tell(viewing: true));
    ref.read(chatRoomProvider(widget.id).notifier).catchUp();
    // 보고 있다고 알리기 전의 읽음과 공감은 오지 않으므로, 알린 뒤에 다시 받아 맞춘다
    _telling.then((_) {
      if (mounted) ref.read(chatRoomProvider(widget.id).notifier).catchUp();
    });
    _read();
  }

  void _stopViewing() {
    _viewing?.cancel();
    _viewing = null;
    _viewingRoom.leave(widget.id);
    _tell(viewing: false);
  }

  // 나갔다가 바로 돌아왔을 때 두 요청이 뒤바뀌지 않게 차례로 보낸다. 알리지 못해도 푸시가 한 번 더 올 뿐이라 화면에는 띄우지 않는다
  void _tell({required bool viewing}) => _telling = _telling.then((_) async {
    try {
      await _repository.setViewing(widget.id, viewing: viewing);
    } on AppException {
      return;
    }
  });

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_viewing != null) Future.microtask(_stopViewing);
    super.dispose();
  }

  void _read() {
    final last = ref.read(chatRoomProvider(widget.id)).messages.lastOrNull?.seq ?? 0;
    if (!_isLooking || last <= _readSeq) return;
    _readSeq = last;
    ref.read(chatRoomProvider(widget.id).notifier).read(last).onError((_, _) {
      // 다음에 다시 알린다
      if (_readSeq == last) _readSeq = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = chatRoomProvider(widget.id);
    ref
      ..listen(provider.select((state) => state.messages.lastOrNull?.seq), (_, _) => _read())
      ..listen(provider.select((state) => state.rejection), (_, rejection) {
        if (rejection != null) showErrorNotice(context, rejection.message);
      });
    final state = ref.watch(provider);
    final detail = state.detail;
    if (detail == null) {
      return SafeArea(
        top: false,
        child: switch (state.error) {
          null => const _RoomSkeleton(),
          AppException(statusCode: 400 || 404) => MessageView(
            scene: SolidScene.lost,
            title: '채팅방을 찾지 못했어요',
            message: '나갔거나 없는 채팅방이에요.',
            actionLabel: '뒤로 가기',
            onAction: () => context.canPop() ? context.pop() : context.go('/'),
          ),
          final error => MessageView.error(error, onRetry: ref.read(provider.notifier).load),
        },
      );
    }
    final notifier = ref.read(provider.notifier);
    final closed = _closedText(detail);
    final profile = _profilePath(detail);
    // 답장을 적는 동안 숨기거나 차단한 메시지면 답장을 그만둔다
    final reply = state.messages.any((it) => it.id == _reply?.id && !it.isNote) ? _reply : null;
    void react(ChatMessage message, ChatReactionType? type) => attempt(context, () => notifier.react(message, type));
    void pick(ChatMessage message) => setState(() => _reply = ChatReply.of(message));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?widget.serviceOf(detail.room.kind).top?.call(detail.room),
        Expanded(
          // 스크롤, 길게 누르기, 말풍선 안의 누르기가 먼저라 빈 곳과 글을 누를 때만 온다
          child: Stack(
            children: [
              GestureDetector(
                excludeFromSemantics: true,
                onTap: () => _composer.currentState?.close(),
                child: MessageLog(
                  top: detail.pin == null ? 0 : ChatSize.cardHeight,
                  messages: state.messages,
                  outgoing: state.outgoing,
                  room: detail.room,
                  participants: detail.participants,
                  badges: {for (final one in detail.participants) one.id: ?one.badge},
                  onOlder: state.hasOlder ? () => attempt(context, notifier.loadOlder) : null,
                  onResend: notifier.resend,
                  onDiscard: notifier.discard,
                  onHold: (message, near) => showMessageMenu(
                    context,
                    ref,
                    detail,
                    message,
                    near,
                    onReply: closed == null ? () => pick(message) : null,
                    onReact: closed == null ? (type) => react(message, type) : null,
                    reaction: state.reactionsOf(message).mine,
                  ),
                  reactionsOf: state.reactionsOf,
                  onReact: react,
                  canReact: closed == null,
                  onReply: closed == null ? pick : null,
                  onProfile: profile == null ? null : () => context.push(profile),
                  onLoadUntil: (seq) => attempt(context, () => notifier.loadUntil(seq)),
                ),
              ),
              if (detail.pin case final pin?)
                Positioned(
                  left: ChatSize.cardSide,
                  right: ChatSize.cardSide,
                  top: 0,
                  child: PinnedNotice(
                    pin: pin,
                    onUnpin: detail.room.closed ? null : () => attempt(context, notifier.unpin),
                  ),
                ),
            ],
          ),
        ),
        if (closed == null)
          MessageComposer(
            key: _composer,
            room: detail.room,
            meetPath: widget.serviceOf(detail.room.kind).meetPath?.call(detail.room),
            reply: reply,
            onCancelReply: () => setState(() => _reply = null),
            onSend: (content, {photos = const [], documents = const [], emoticon}) {
              notifier.send(content, photos: photos, documents: documents, reply: reply, emoticon: emoticon);
              final memberId = ref.read(meProvider).value?.id;
              if (emoticon != null && memberId != null) unawaited(addRecentEmoticon(memberId, emoticon.id));
              setState(() => _reply = null);
            },
          )
        else
          SafeArea(top: false, child: _Closed(closed)),
      ],
    );
  }

  /// 더 보낼 수 없는 까닭.
  String? _closedText(ChatRoomDetail detail) {
    if (detail.room.closed) return '세종캠퍼스에서 닫은 채팅방이에요. 지난 대화는 볼 수 있어요.';
    if (detail.room.isGroup) return null;
    final other = _otherOf(detail);
    if (other == null) return '상대가 채팅방에서 나갔어요. 지난 대화는 볼 수 있어요.';
    return other.blocked ? '내가 차단한 학생이에요. 내 정보에서 차단을 풀면 다시 대화할 수 있어요.' : null;
  }
}

/// 보낼 수 없는 방의 메시지 칸 자리.
class _Closed extends StatelessWidget {
  const _Closed(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.strokeWeak)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
    child: Text(keepWords(text), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
  );
}

class _RoomSkeleton extends StatelessWidget {
  const _RoomSkeleton();

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      for (final (width, mine) in const [(180.0, false), (140.0, true), (220.0, false), (160.0, true)]) ...[
        Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Skeleton(width: width, height: 35, radius: ChatSize.bubbleRadius),
        ),
        const SizedBox(height: AppSpace.s12),
      ],
    ],
  );
}
