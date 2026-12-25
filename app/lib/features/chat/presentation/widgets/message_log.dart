import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/chat.dart';
import 'message_line.dart';

const _downPath = 'M12 5v14M6 13l6 6 6-6';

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
    required this.myId,
    required this.isGroup,
    required this.badges,
    required this.participants,
    required this.onOlder,
    required this.onResend,
    required this.onDiscard,
    required this.onHold,
  });

  final List<ChatMessage> messages;
  final List<OutgoingMessage> outgoing;
  final String myId;
  final bool isGroup;

  /// 참여자 id마다의 글쓴이, 운영진 표시.
  final Map<String, String> badges;

  /// 안 읽은 사람을 센다.
  final List<ChatParticipant> participants;

  /// 더 받을 것이 없으면 null이다.
  final VoidCallback? onOlder;
  final ValueChanged<OutgoingMessage> onResend;
  final ValueChanged<OutgoingMessage> onDiscard;

  /// 메시지를 길게 눌렀다.
  final ValueChanged<ChatMessage> onHold;

  @override
  State<MessageLog> createState() => _MessageLogState();
}

class _MessageLogState extends State<MessageLog> {
  static const _center = ValueKey('center');

  // 맨 아래의 빈자리는 기준 아래에 있어 새 메시지가 붙어도 보던 줄이 밀리지 않는다
  static const _end = -AppSpace.s12;

  final _scroll = ScrollController(initialScrollOffset: _end);

  /// 기준 메시지. null이면 가장 최근 것이다.
  String? _pivot;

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
    for (var index = _count - 1; index >= 0; index--) {
      if (_keyAt(index) == pivot) return _count - 1 - index;
    }
    return 0;
  }

  bool get _isAtEnd => !_scroll.hasClients || _scroll.offset < _scroll.position.minScrollExtent + _nearEnd;

  @override
  void didUpdateWidget(MessageLog old) {
    super.didUpdateWidget(old);
    // 내가 보냈으면 어디를 보고 있었든 맨 아래로 간다
    if (widget.outgoing.length > old.outgoing.length || _isAtEnd) {
      _goToEnd();
    } else if (_pivot == null && old.messages.length + old.outgoing.length > 0) {
      _pivot = old.outgoing.lastOrNull?.clientMessageId ?? old.messages.last.clientMessageId ?? old.messages.last.id;
    }
  }

  void _goToEnd() {
    _pivot = null;
    if (_scroll.hasClients) _scroll.jumpTo(_end);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < _nearStart) widget.onOlder?.call();
    // 새로 온 것까지 다 내려왔으면 알림을 치운다
    if (notification is ScrollEndNotification && _newer > 0 && _isAtEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(_goToEnd);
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
      .where((one) => one.lastReadSeq < message.seq && one.id != message.senderId && one.id != widget.myId)
      .length;

  Widget _line(int index) {
    final messages = widget.messages;
    if (index >= messages.length) {
      final message = widget.outgoing[index - messages.length];
      return OutgoingLine(
        key: ValueKey(message.clientMessageId),
        message: message,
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
      mine: message.senderId == widget.myId,
      isGroup: widget.isGroup,
      badge: widget.badges[message.senderId],
      unread: _unreadOf(message),
      onHold: () => widget.onHold(message),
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
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // 기준 앞의 조각은 아래로 자란다
              SliverPadding(
                padding: const EdgeInsets.only(bottom: AppSpace.s12),
                sliver: SliverList.builder(itemCount: newer, itemBuilder: (_, index) => _line(older + index)),
              ),
              SliverPadding(
                key: _center,
                padding: const EdgeInsets.only(top: AppSpace.s12),
                sliver: SliverList.builder(itemCount: older, itemBuilder: (_, index) => _line(older - 1 - index)),
              ),
            ],
          ),
        ),
        if (newer > 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: AppSpace.s12,
            child: Center(child: _NewMessageButton(onTap: () => setState(_goToEnd))),
          ),
      ],
    );
  }
}

/// 위를 보고 있을 때 새 메시지가 왔다고 알린다.
class _NewMessageButton extends StatelessWidget {
  const _NewMessageButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.bgFloating,
    elevation: 4,
    shadowColor: context.colors.shadow,
    borderRadius: BorderRadius.circular(AppRadius.bubble),
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.bubble),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s6,
          children: [
            Text(
              '새 메시지 보기',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.colors.fgNeutral, fontWeight: AppFont.bold),
            ),
            const LineIcon(_downPath, size: 16),
          ],
        ),
      ),
    ),
  );
}
