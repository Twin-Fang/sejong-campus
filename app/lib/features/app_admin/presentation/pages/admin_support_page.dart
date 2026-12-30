import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../chat/presentation/chat_labels.dart';
import '../../../chat/presentation/chat_sizes.dart';
import '../../../chat/presentation/widgets/chat_face.dart';
import '../../../chat/presentation/widgets/chat_kinds.dart';
import '../../../chat/presentation/widgets/chat_theme.dart';
import '../../../chat/presentation/widgets/message_line.dart';
import '../../../chat/presentation/widgets/unread_badge.dart';
import '../../../emoticon/presentation/widgets/emoticon_image.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/admin_permission.dart';
import '../../domain/entities/admin_support.dart';
import '../admin_lock.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_files.dart';
import '../widgets/admin_paged.dart';
import '../widgets/admin_parts.dart';

const _maxLength = 1000;
const _refreshEvery = Duration(seconds: 5);

/// 세종캠퍼스 이름으로 메시지를 주고받은 학생. 새로 보내는 것은 학생 상세에서 시작한다.
class AdminSupportPage extends ConsumerStatefulWidget {
  const AdminSupportPage({super.key});

  @override
  ConsumerState<AdminSupportPage> createState() => _AdminSupportPageState();
}

class _AdminSupportPageState extends ConsumerState<AdminSupportPage> {
  bool _isUnread = false;
  int _pages = 1;

  void _select(bool isUnread) => setState(() {
    _isUnread = isUnread;
    _pages = 1;
  });

  @override
  Widget build(BuildContext context) {
    final keys = [for (var page = 0; page < _pages; page++) (isUnread: _isUnread, page: page)];
    return ChatTheme(
      child: AdminScaffold(
        title: '학생 메시지',
        onRefresh: () async {
          refreshAdminSupport(ProviderScope.containerOf(context));
          await ref.read(adminSupportRoomsProvider(keys.first).future).then((_) {}, onError: (_) {});
        },
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ChatSize.listSide),
            child: Row(
              spacing: ChatSize.kindGap,
              children: [
                for (final (isUnread, label) in const [(false, '모두'), (true, '새 답장')])
                  ChatKindChip(label: label, isSelected: _isUnread == isUnread, onTap: () => _select(isUnread)),
              ],
            ),
          ),
          ...pagedRows(
            pages: [for (final key in keys) ref.watch(adminSupportRoomsProvider(key))],
            empty: _isUnread ? '답장을 모두 읽었어요' : '학생 관리에서 메시지를 보내면 여기에 보여요',
            row: _RoomRow.new,
            onMore: () => setState(() => _pages++),
            onRetry: () => ref.invalidate(adminSupportRoomsProvider(keys.last)),
          ),
        ],
      ),
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow(this.room);

  final SupportRoom room;

  String get _last => room.hasLeft
      ? '채팅방에서 나갔어요'
      : '${room.isLastOfficial ? '보냄: ' : ''}${room.lastMessage.isEmpty ? '사진이나 파일을 보냈어요' : room.lastMessage}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final faint = textTheme.bodyMedium?.copyWith(fontSize: ChatSize.listTime, color: context.colors.fgSubtle);
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/admin/support/${room.memberId}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: ChatSize.listSide, vertical: ChatSize.rowPadding),
          child: Row(
            spacing: ChatSize.listFaceGap,
            children: [
              ChatPortrait(room.face, size: ChatSize.listFace),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: room.name,
                        children: [TextSpan(text: '  ${room.studentId}', style: faint)],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(fontSize: ChatSize.listName, height: 1.35),
                    ),
                    Text(
                      _last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: ChatSize.listPreview,
                        height: ChatSize.listPreviewLine,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.s4,
                children: [
                  if (room.lastAt case final at?) Text(roomTimeText(at), style: faint),
                  if (room.unreadCount > 0) UnreadBadge(room.unreadCount, label: '새 답장 ${room.unreadCount}개'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 학생 한 명과의 대화. 보고 있는 동안 5초마다 새 메시지를 받고 읽은 것으로 한다.
class AdminSupportRoomPage extends ConsumerStatefulWidget {
  const AdminSupportRoomPage({super.key, required this.id});

  /// 학생의 회원 id.
  final String id;

  @override
  ConsumerState<AdminSupportRoomPage> createState() => _AdminSupportRoomPageState();
}

class _AdminSupportRoomPageState extends ConsumerState<AdminSupportRoomPage> with AdminAction {
  final _text = TextEditingController();
  late final Timer _timer;
  SupportRoom? _room;
  List<SupportMessage> _messages = const [];
  bool _hasMore = false;
  Future<void>? _loading;
  Object? _error;

  /// 여기까지 읽었다고 알렸다.
  int _readSeq = 0;

  /// 보내졌는지 모른 채 다시 보내도 한 번만 남게 같은 글에는 같은 값을 쓴다.
  ({String content, String id})? _sending;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(_refreshEvery, (_) {
      if (_isWatching) _load();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _text.dispose();
    super.dispose();
  }

  // 잠겼거나 다른 화면이 덮고 있으면 읽은 것이 아니다
  bool get _isWatching =>
      (ModalRoute.of(context)?.isCurrent ?? true) &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      ref.read(adminLockProvider).access == AdminAccess.open;

  /// 받고 있으면 그것을 함께 기다린다.
  Future<void> _load() => _loading ??= _fetch().whenComplete(() => _loading = null);

  Future<void> _fetch() async {
    final repository = ref.read(adminRepositoryProvider);
    try {
      final (room, page) = await (repository.getSupportRoom(widget.id), repository.getSupportMessages(widget.id)).wait;
      if (!mounted) return;
      setState(() {
        _room = room;
        _error = null;
        _connect(page);
      });
      _read();
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (failed) {
      final error = failed.errors.$1 ?? failed.errors.$2;
      if (mounted) setState(() => _error = error?.error);
    }
  }

  // 이미 받은 이전 대화에 최근 것을 잇는다. 그사이에 빠진 것이 있으면 최근 것부터 다시 보인다
  void _connect(SupportPage latest) {
    final first = latest.messages.firstOrNull?.seq ?? 0;
    final older = _messages.where((message) => message.seq < first).toList();
    final isJoined = older.isNotEmpty && older.last.seq == first - 1;
    _messages = [if (isJoined) ...older, ...latest.messages];
    if (!isJoined) _hasMore = latest.hasMore;
  }

  void _read() {
    final last = _messages.lastOrNull?.seq ?? 0;
    if (last <= _readSeq || !_isWatching) return;
    final container = ProviderScope.containerOf(context);
    ref.read(adminRepositoryProvider).readSupport(widget.id, last).then((_) {
      _readSeq = last;
      refreshAdminSupport(container);
      // 알리지 못하면 다음에 새로 받을 때 다시 알린다
    }, onError: (_) {});
  }

  Future<void> _loadOlder() => run(() async {
    final page = await ref.read(adminRepositoryProvider).getSupportMessages(widget.id, beforeSeq: _messages.first.seq);
    if (!mounted) return;
    setState(() {
      _messages = [...page.messages, ..._messages];
      _hasMore = page.hasMore;
    });
  });

  Future<void> _send() async {
    final content = _text.text.trim();
    if (_sending?.content != content) _sending = (content: content, id: newId());
    final container = ProviderScope.containerOf(context);
    final done = await run(() => ref.read(adminRepositoryProvider).sendSupport(widget.id, _sending!.id, content));
    if (!done) return;
    _sending = null;
    refreshAdminSupport(container);
    if (!mounted) return;
    _text.clear();
    // 보내기 전에 묻기 시작한 것에는 방금 보낸 말이 없다
    await _loading;
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final error = _error;
    return ChatTheme(
      child: BackScaffold(
        title: room?.name ?? '학생 메시지',
        subtitle: room?.about,
        canShare: false,
        actions: [
          if (room != null)
            if (ref.watch(adminMeProvider).value?.can(AdminPermission.memberView) ?? false)
              TextButton(onPressed: () => context.push('/admin/members/${widget.id}'), child: const Text('학생 정보')),
        ],
        body: room == null
            ? error == null
                  ? const SkeletonList()
                  : MessageView.error(
                      error,
                      onRetry: () {
                        setState(() => _error = null);
                        _load();
                      },
                    )
            : Column(
                children: [
                  if (room.hasLeft) const AdminNote('학생이 채팅방에서 나갔어요. 메시지를 보내면 학생의 채팅에 다시 보여요.'),
                  if (error != null) AdminNote('새 메시지를 받지 못했어요. ${errorMessageOf(error)}'),
                  Expanded(child: _log()),
                  _write(),
                ],
              ),
      ),
    );
  }

  // 뒤집어 그려서 처음부터 맨 아래가 보이고, 이전 대화를 이어도 보던 자리가 그대로다
  Widget _log() => ListView.builder(
    reverse: true,
    padding: const EdgeInsets.only(bottom: AppSpace.s12),
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    itemCount: _messages.length + 1,
    itemBuilder: (_, index) {
      if (index == _messages.length) {
        return _hasMore
            ? Center(
                child: AppLinkButton(label: '이전 메시지 보기', onPressed: isBusy ? null : _loadOlder),
              )
            : _messages.isEmpty
            ? const Center(child: AdminNote('첫 메시지를 보내 보세요'))
            : const SizedBox.shrink();
      }
      final at = _messages.length - 1 - index;
      return _Line(_messages[at], key: ValueKey(_messages[at].id), before: at == 0 ? null : _messages[at - 1]);
    },
  );

  Widget _write() {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s14, AppSpace.s8, AppSpace.s14, AppSpace.s12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(ChatSize.writeRadius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 4,
                maxLength: _maxLength,
                textInputAction: TextInputAction.newline,
                style: style,
                decoration: InputDecoration(
                  hintText: '세종캠퍼스 이름으로 보내기',
                  hintStyle: style?.copyWith(color: colors.fgSubtle),
                  hintMaxLines: 1,
                  counterText: '',
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.fromLTRB(AppSpace.s16, 13, AppSpace.s8, 13),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: _text,
              builder: (_, _) => TextButton(
                onPressed: isBusy || _text.text.trim().isEmpty ? null : _send,
                child: Text(isBusy ? '보내는 중' : '보내기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 대화의 한 줄. 세종캠퍼스가 한 말은 오른쪽, 학생이 한 말은 왼쪽에 둔다.
class _Line extends StatelessWidget {
  const _Line(this.message, {super.key, required this.before});

  final SupportMessage message;
  final SupportMessage? before;

  @override
  Widget build(BuildContext context) {
    final before = this.before;
    final isNewDay = before == null || !DateUtils.isSameDay(seoulTime(before.at), seoulTime(message.at));
    final starts = isNewDay || before.isNote || before.by != message.by;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isNewDay) MessageNote(chatDayText(message.at)),
        message.isNote ? MessageNote(message.text) : _said(context, starts),
      ],
    );
  }

  Widget _said(BuildContext context, bool starts) {
    final by = message.by;
    final mine = by != null;
    final small = Theme.of(context).textTheme.labelSmall
        ?.copyWith(fontSize: ChatSize.meta, height: 1.25, color: context.colors.fgSubtle);
    final time = Text(chatClockText(message.at), style: small);
    return Padding(
      padding: EdgeInsets.fromLTRB(ChatSize.side, starts ? ChatSize.startGap : ChatSize.joinedGap, ChatSize.side, 0),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        spacing: ChatSize.nameGap,
        children: [
          if (mine && starts) Text('$by 님이 보냄', style: small?.copyWith(fontSize: ChatSize.name)),
          if (message.isHidden) Text('숨긴 메시지', style: small?.copyWith(color: context.colors.fgBrand)),
          Row(
            mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: ChatSize.metaGap,
            children: [
              if (mine) time,
              Flexible(
                child: Column(
                  crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  spacing: ChatSize.joinedGap,
                  children: [
                    if (message.emoticonUrl case final url?)
                      EmoticonImage(url, size: emoticonMessageSize, label: '이모티콘'),
                    if (message.files.isNotEmpty)
                      SizedBox(width: ChatSize.photo, child: AdminFiles(message.files, side: 0)),
                    if (message.text.isNotEmpty) MessageBubble(message.text, mine: mine, hasTail: starts),
                  ],
                ),
              ),
              if (!mine) time,
            ],
          ),
        ],
      ),
    );
  }
}
