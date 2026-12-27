import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import 'chat_face.dart';
import 'floating_card.dart';
import 'message_line.dart';
import 'message_reactions.dart';
import 'round_button.dart';

const _downPath = 'm6 9 6 6 6-6';

// 이만큼 안이면 맨 아래를 보고 있는 것으로 친다
const _nearEnd = 80.0;

// 맨 위에 닿기 전에 이전 메시지를 미리 받는다
const _nearStart = 600.0;

/// 대화. 맨 아래가 가장 최근이고, 위로 올리면 이전 메시지를 이어 받는다.
///
/// 보던 위치가 튀지 않게 목록을 기준 메시지에서 둘로 나눈다. 기준과 그 앞은 위로, 기준 뒤에 온 것은 아래로 자라서
/// 어느 쪽이 늘어도 보고 있는 줄은 그대로 있다. 맨 아래를 보고 있으면 기준을 가장 최근 것으로 옮긴다.
class MessageLog extends StatefulWidget {
  const MessageLog({
    super.key,
    required this.messages,
    required this.outgoing,
    required this.room,
    required this.badges,
    required this.participants,
    required this.onOlder,
    required this.onResend,
    required this.onDiscard,
    required this.onHold,
    required this.onReply,
    required this.reactionsOf,
    required this.onReact,
    required this.canReact,
    required this.onProfile,
    required this.onLoadUntil,
    required this.top,
  });

  final List<ChatMessage> messages;
  final List<OutgoingMessage> outgoing;
  final ChatRoom room;

  /// 참여자 id마다의 글쓴이, 운영진 표시.
  final Map<String, String> badges;

  /// 안 읽은 사람을 센다.
  final List<ChatParticipant> participants;

  /// 더 받을 것이 없으면 null이다.
  final VoidCallback? onOlder;
  final ValueChanged<OutgoingMessage> onResend;
  final ValueChanged<OutgoingMessage> onDiscard;

  /// 메시지를 길게 눌렀다.
  final void Function(ChatMessage message, Rect near) onHold;

  /// 더 보낼 수 없는 방이면 null이다.
  final ValueChanged<ChatMessage>? onReply;

  final ChatReactions Function(ChatMessage message) reactionsOf;

  /// 공감하거나, null이면 거둔다.
  final void Function(ChatMessage message, ChatReactionType? type) onReact;

  /// 더 보낼 수 없는 방이면 내 공감을 거두는 것만 된다.
  final bool canReact;

  /// 상대의 프로필을 연다. 이름을 가린 방과 단체 방이면 null이다.
  final VoidCallback? onProfile;

  /// 그 번호의 이전 메시지까지 받는다. 다 받으면 끝난다.
  final Future<void> Function(int seq) onLoadUntil;

  /// 대화 위에 뜬 공지가 가리는 높이. 맨 위의 메시지가 가리지 않게 비운다.
  final double top;

  @override
  State<MessageLog> createState() => _MessageLogState();
}

class _MessageLogState extends State<MessageLog> {
  final _center = GlobalKey();

  // 맨 아래의 빈자리는 기준 아래에 있어 새 메시지가 붙어도 보던 줄이 밀리지 않는다
  static const _end = -AppSpace.s12;

  final _scroll = ScrollController(initialScrollOffset: _end);

  /// [_pivot]이 이 값이면 첫 메시지의 앞이 기준이다. 첫 메시지를 화면 맨 위에 붙여, 그 위로 빈 화면이 열리지 않는다.
  static const _start = 'start';

  /// 기준 메시지. null이면 가장 최근 것이다.
  String? _pivot;

  /// 위를 보고 있는 동안 남이 보낸 가장 최근 것.
  ChatMessage? _unseen;

  /// 맨 아래에서 떨어져 위를 보고 있다.
  bool _isAway = false;

  /// 답장에서 옮겨 간 메시지와 그 자리.
  ({String id, GlobalKey key})? _found;

  /// 옮겨 가는 중에는 화면의 길이가 아직 맞지 않아, 맨 아래를 보고 있는지 따지지 않는다.
  bool _isGoing = false;

  int get _count => widget.messages.length + widget.outgoing.length;

  /// 보내던 것이 서버에 저장돼도 같은 줄로 본다.
  String _keyAt(int index) {
    if (index >= widget.messages.length) return widget.outgoing[index - widget.messages.length].clientMessageId;
    final message = widget.messages[index];
    return message.clientMessageId ?? message.id;
  }

  /// 기준 뒤에 있는 줄 수.
  int get _newer {
    final pivot = _pivot;
    if (pivot == null) return 0;
    if (_isFromStart) return _count;
    for (var index = _count - 1; index >= 0; index--) {
      if (_keyAt(index) == pivot) return _count - 1 - index;
    }
    return 0;
  }

  /// 이전 메시지가 더 있으면 첫 메시지가 아니다.
  bool get _isFromStart => _pivot == _start && widget.onOlder == null;

  bool get _isAtEnd => !_scroll.hasClients || _scroll.offset < _scroll.position.minScrollExtent + _nearEnd;

  @override
  void didUpdateWidget(MessageLog old) {
    super.didUpdateWidget(old);
    if (_isGoing) return;
    // 내가 보냈으면 어디를 보고 있었든 맨 아래로 간다
    if (widget.outgoing.length > old.outgoing.length || _isAtEnd) {
      _goToEnd();
    } else if (_pivot == null && old.messages.length + old.outgoing.length > 0) {
      _pivot = old.outgoing.lastOrNull?.clientMessageId ?? old.messages.last.clientMessageId ?? old.messages.last.id;
    }
    final last = widget.messages.lastOrNull;
    if (_pivot != null &&
        last != null &&
        !last.isNote &&
        last.id != old.messages.lastOrNull?.id &&
        last.senderId != widget.room.myParticipantId) {
      _unseen = last;
    }
  }

  /// 답장한 메시지를 기준으로 삼아 화면 가운데로 옮겨 가고 잠깐 짚어 준다. 아직 받지 않은 옛것이면 거기까지 받는다.
  Future<void> _go(ChatReply reply) async {
    bool isTarget(ChatMessage message) => message.id == reply.id;
    if (!widget.messages.any(isTarget)) {
      await widget.onLoadUntil(reply.seq!);
      await WidgetsBinding.instance.endOfFrame;
    }
    final target = mounted ? widget.messages.where(isTarget).firstOrNull : null;
    if (target == null) return;
    final key = GlobalKey();
    _isGoing = true;
    setState(() {
      _pivot = target.clientMessageId ?? target.id;
      _found = (id: target.id, key: key);
    });
    _scroll.jumpTo(0);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final older = _center.currentContext!.findRenderObject()! as RenderSliver;
    if (widget.onOlder == null && older.geometry!.scrollExtent < _scroll.position.viewportDimension) {
      setState(() => _pivot = _start);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    } else if (key.currentContext case final found? when found.mounted) {
      Scrollable.ensureVisible(found, alignment: .5);
    }
    // 화면 낭독기도 옮겨 간 메시지를 읽는다
    key.currentContext?.findRenderObject()?.sendSemanticsEvent(const FocusSemanticEvent());
    _isGoing = false;
  }

  void _goToEnd() {
    _pivot = null;
    _unseen = null;
    _isAway = false;
    if (_scroll.hasClients) _scroll.jumpTo(_end);
    // 목록이 화면 밖의 줄 높이를 잘못 알고 자리를 고치면 맨 아래에서 밀려난다. 다 그린 뒤에 한 번 더 맞춘다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pivot == null && !_isGoing && _scroll.offset != _end) _scroll.jumpTo(_end);
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < _nearStart) widget.onOlder?.call();
    // 새로 온 것까지 다 내려왔으면 알림을 치운다
    if (notification is ScrollEndNotification && !_isGoing && _newer > 0 && _isAtEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(_goToEnd);
      });
    } else if (!_isGoing && _isAway == _isAtEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isAway == _isAtEnd) setState(() => _isAway = !_isAway);
      });
    }
    return false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// 아직 읽지 않은 사람 수. 보낸 사람과, 지금 보고 있는 나는 뺀다.
  int _unreadOf(ChatMessage message) => widget.participants
      .where(
        (one) => one.lastReadSeq < message.seq && one.id != message.senderId && one.id != widget.room.myParticipantId,
      )
      .length;

  Widget _line(int index) {
    final messages = widget.messages;
    if (index >= messages.length) {
      final message = widget.outgoing[index - messages.length];
      return OutgoingLine(
        key: ValueKey(message.clientMessageId),
        message: message,
        room: widget.room,
        onGo: _go,
        onResend: () => widget.onResend(message),
        onDiscard: () => widget.onDiscard(message),
      );
    }
    final message = messages[index];
    return MessageLine(
      key: ValueKey(_keyAt(index)),
      message: message,
      before: index > 0 ? messages[index - 1] : null,
      after: index + 1 < messages.length ? messages[index + 1] : null,
      room: widget.room,
      badge: widget.badges[message.senderId],
      unread: _unreadOf(message),
      onHold: (near) => widget.onHold(message, near),
      onReply: widget.onReply == null ? null : () => widget.onReply!(message),
      onGo: _go,
      reactions: MessageReactions(
        message: message,
        reactions: widget.reactionsOf(message),
        room: widget.room,
        onReact: (type) => widget.onReact(message, type),
        canReact: widget.canReact,
      ),
      onProfile: widget.onProfile,
      found: message.id == _found?.id ? _found!.key : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final newer = _newer, older = _count - newer;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: CustomScrollView(
            controller: _scroll,
            reverse: true,
            center: _center,
            anchor: _isFromStart ? 1 : 0,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // 기준 앞의 조각은 아래로 자란다
              SliverPadding(
                padding: const EdgeInsets.only(bottom: AppSpace.s12),
                sliver: SliverList.builder(itemCount: newer, itemBuilder: (_, index) => _line(older + index)),
              ),
              SliverPadding(
                key: _center,
                padding: EdgeInsets.only(top: AppSpace.s12 + widget.top),
                sliver: SliverList.builder(itemCount: older, itemBuilder: (_, index) => _line(older - 1 - index)),
              ),
            ],
          ),
        ),
        if (_unseen case final unseen?)
          Positioned(
            left: ChatSize.cardSide,
            right: ChatSize.cardSide,
            bottom: ChatSize.cardSide,
            child: _NewMessage(unseen, room: widget.room, onTap: () => setState(_goToEnd)),
          )
        else if (_isAway)
          Positioned(
            right: ChatSize.toEndSide,
            bottom: ChatSize.toEndBottom,
            child: _ToEndButton(onTap: () => setState(_goToEnd)),
          ),
      ],
    );
  }
}

/// 위를 보고 있을 때 온 새 메시지. 누르면 맨 아래로 간다.
class _NewMessage extends StatelessWidget {
  const _NewMessage(this.message, {required this.room, required this.onTap});

  final ChatMessage message;
  final ChatRoom room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: ChatSize.cardFont, height: 1.3);
    return FloatingCard(
      child: Semantics(
        button: true,
        hint: '새 메시지 보기',
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: ChatSize.cardHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s6),
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  SenderFace(name: message.sender, avatar: message.avatar, size: 24),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: ChatSize.cardName),
                    child: Text(
                      senderName(room, message.sender),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style?.copyWith(fontWeight: AppFont.semibold, color: context.colors.fgNeutral),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      previewText(message).replaceAll('\n', ' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                  const LineIcon(_downPath, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 맨 아래로 가는 동그란 단추. 위를 보고 있으면 늘 있다.
class _ToEndButton extends StatelessWidget {
  const _ToEndButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '맨 아래로',
    onPressed: onTap,
    style: roundButtonStyle(context, size: ChatSize.toEnd),
    icon: const LineIcon(_downPath, size: 22),
  );
}
