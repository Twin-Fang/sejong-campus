import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

// 아래에서 묶인 오류를 풀 때 쓰는 것은 dart:async의 AsyncError다
import 'package:flutter_riverpod/flutter_riverpod.dart' hide AsyncError;
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/new_id.dart';
import '../../../emoticon/domain/entities/emoticon.dart';
import '../../chat_providers.dart';
import '../../data/chat_socket.dart';
import '../../domain/entities/chat.dart';
import '../../domain/repositories/chat_repository.dart';
import 'chat_rooms_provider.dart';

// 실시간으로 뒤섞여 온 것은 곧 채워지므로 잠깐 기다렸다가 빠진 것만 받는다
const _fillDelay = Duration(milliseconds: 300);

// 서버가 한 번에 주는 가장 큰 수다
const _maxPage = 100;

class ChatRoomState {
  const ChatRoomState({
    this.detail,
    this.error,
    this.messages = const [],
    this.hasOlder = false,
    this.outgoing = const [],
    this.rejection,
    this.reactions = const {},
  });

  /// 처음 받기 전에는 null이다.
  final ChatRoomDetail? detail;
  final Object? error;

  /// 번호가 작은 것부터다.
  final List<ChatMessage> messages;
  final bool hasOlder;
  final List<OutgoingMessage> outgoing;

  /// 서버가 방금 메시지를 거절한 까닭. 같은 까닭이 이어져도 다시 알리게 메시지마다 새 값이다.
  final ({String message, String clientMessageId})? rejection;

  /// 메시지를 받은 뒤에 바뀐 공감. 메시지 id마다다.
  final Map<String, ChatReactions> reactions;

  ChatReactions reactionsOf(ChatMessage message) => reactions[message.id] ?? message.reactions;

  ChatRoomState copyWith({
    ChatRoomDetail? detail,
    Object? error,
    List<ChatMessage>? messages,
    bool? hasOlder,
    List<OutgoingMessage>? outgoing,
    ({String message, String clientMessageId})? rejection,
    Map<String, ChatReactions>? reactions,
  }) => ChatRoomState(
    detail: detail ?? this.detail,
    error: error ?? this.error,
    messages: messages ?? this.messages,
    hasOlder: hasOlder ?? this.hasOlder,
    outgoing: outgoing ?? this.outgoing,
    rejection: rejection ?? this.rejection,
    reactions: reactions ?? this.reactions,
  );
}

final chatRoomProvider = NotifierProvider.autoDispose.family<ChatRoomNotifier, ChatRoomState, String>(
  ChatRoomNotifier.new,
);

/// 메시지의 사진.
final chatPhotoProvider = FutureProvider.autoDispose.family<Uint8List, ({ChatMessage message, String photoId})>(
  (ref, key) => ref.watch(chatRepositoryProvider).getFile(key.message, key.photoId),
);

/// 메시지에 공감한 사람.
final chatReactorsProvider = FutureProvider.autoDispose.family<List<ChatReactor>, ChatMessage>(
  (ref, message) => ref.watch(chatRepositoryProvider).getReactors(message),
);

/// 채팅방 하나. 처음에 최근 메시지를 받고, 그 뒤는 실시간으로 받으며 빠진 것은 번호로 이어 받는다.
class ChatRoomNotifier extends Notifier<ChatRoomState> implements ChatListener {
  ChatRoomNotifier(this._roomId);

  final String _roomId;

  /// 여기까지는 빠진 번호가 없는지 이미 확인했다. 처음 받기 전에는 null이다.
  int? _filled;
  int _highest = 0;
  Timer? _filling;

  /// 다음에 이어 받을 때 화면에 있는 것도 다시 받는다.
  bool _recheck = false;
  Future<void>? _loadingOlder;

  /// 메시지를 받은 뒤에 바뀐 공감과, 그것이 몇 번째로 바뀐 것인지. 메시지를 그보다 늦게 다시 받으면 지운다.
  final _changed = <String, ({int order, ChatReactions reactions})>{};
  int _order = 0;

  /// 메시지마다 실시간으로 온 가장 큰 version.
  final _versions = <String, int>{};

  /// 아직 서버에 다 보내지 못한 내 공감. 먼저 화면에 보인다.
  final _reacting = <String, ChatReactionType?>{};
  Future<void> _sending = Future.value();

  /// 보내지 못한 메시지가 있으면 방을 나갔다 와도 남게 붙잡아 둔다.
  KeepAliveLink? _unsent;

  ChatRepository get _repository => ref.read(chatRepositoryProvider);

  @override
  ChatRoomState build() {
    // 로그인이 바뀌면 앞 학생의 대화를 버린다
    ref.watch(sessionTokenProvider);
    final socket = ref.watch(chatSocketProvider);
    socket?.addListener(this);
    ref.onDispose(() {
      socket?.removeListener(this);
      _filling?.cancel();
      _filling = null;
    });
    _filled = null;
    _highest = 0;
    _recheck = false;
    _unsent = null;
    _changed.clear();
    _versions.clear();
    _reacting.clear();
    Future.microtask(load);
    return const ChatRoomState();
  }

  /// 처음 받거나, 실패한 뒤 다시 받는다.
  Future<void> load() async {
    if (!ref.mounted) return;
    state = ChatRoomState(messages: state.messages, outgoing: state.outgoing, reactions: state.reactions);
    try {
      await reload();
      // 받는 동안 온 것이 있으면 이어 받는다
      if (ref.mounted && (_recheck || _highest > (_filled ?? 0))) _fillSoon();
    } catch (error) {
      if (ref.mounted) state = state.copyWith(error: error);
    }
  }

  /// 최근 메시지부터 새로 채운다. 차단한 뒤에는 그 참여자의 id를 주어 이미 받은 말도 뺀다.
  Future<void> reload({String? blockedId}) async {
    final since = _order;
    final (detail, page) = await (_repository.getRoom(_roomId), _repository.getMessages(_roomId)).wait
        // 화면은 묶인 오류를 모르므로 앞의 것 하나를 준다
        .onError<ParallelWaitError<dynamic, (AsyncError?, AsyncError?)>>(
          (error, _) => throw (error.errors.$1 ?? error.errors.$2)!.error,
        );
    if (!ref.mounted) return;
    final last = page.messages.lastOrNull?.seq ?? 0;
    final newer = state.messages.where((it) => it.seq > last && it.senderId != blockedId);
    state = ChatRoomState(
      detail: _keepReads(detail),
      messages: _merge(page.messages, newer),
      hasOlder: page.hasMore,
      outgoing: state.outgoing,
      reactions: _reactionsAfter(page.messages, since),
    );
    _filled = max(_filled ?? 0, last);
  }

  /// 방의 이름과 사람만 다시 받는다. 실패하면 보던 것을 둔다.
  Future<void> reloadDetail() async {
    try {
      final detail = await _repository.getRoom(_roomId);
      if (ref.mounted) state = state.copyWith(detail: _keepReads(detail));
    } on AppException catch (error) {
      if (ref.mounted) _closeIfGone(error);
    }
  }

  @override
  void onMessage(ChatMessage message) {
    if (message.roomId != _roomId) return;
    _receive(message);
    // 안내가 오면 드나든 사람이나 고정한 공지가 바뀐 것이다
    if (message.isNote) reloadDetail().ignore();
  }

  @override
  void onRead(ChatRead read) {
    final detail = state.detail;
    if (read.roomId != _roomId || detail == null) return;
    state = state.copyWith(
      detail: (
        room: detail.room,
        participants: [
          for (final one in detail.participants) one.id == read.participantId ? one.readUpTo(read.seq) : one,
        ],
        pin: detail.pin,
      ),
    );
  }

  /// 방을 받는 동안 실시간으로 온 읽음을 잃지 않는다.
  ChatRoomDetail _keepReads(ChatRoomDetail detail) {
    final reads = {for (final one in state.detail?.participants ?? const <ChatParticipant>[]) one.id: one.lastReadSeq};
    return (
      room: detail.room,
      participants: [for (final one in detail.participants) one.readUpTo(reads[one.id] ?? 0)],
      pin: detail.pin,
    );
  }

  @override
  void onReaction(ChatReactionChange change) {
    if (change.roomId != _roomId || change.version <= (_versions[change.messageId] ?? 0)) return;
    _versions[change.messageId] = change.version;
    _change(change.messageId, change.reactions);
  }

  void _change(String messageId, ChatReactions reactions) {
    _changed[messageId] = (order: ++_order, reactions: reactions);
    _showReactions();
  }

  void _showReactions() => state = state.copyWith(reactions: _reactionsAfter(const [], _order));

  /// [_order]가 [since]일 때 부탁해서 받은 [messages]에 이미 담긴 것을 지우고, 화면에 보일 공감을 준다.
  Map<String, ChatReactions> _reactionsAfter(List<ChatMessage> messages, int since) {
    final received = {for (final it in messages) it.id: it.reactions};
    _changed.removeWhere((id, it) => received.containsKey(id) && it.order <= since);
    return {
      for (final MapEntry(:key, :value) in _changed.entries) key: value.reactions,
      for (final MapEntry(:key, :value) in _reacting.entries)
        key: (_changed[key]?.reactions ?? received[key] ?? _reactionsOfMessage(key)).react(value),
    };
  }

  ChatReactions _reactionsOfMessage(String id) =>
      state.messages.where((it) => it.id == id).firstOrNull?.reactions ?? ChatReactions.none;

  /// 공감하거나([type]) 거둔다(null). 바로 보이고, 실패하면 되돌리고 던진다. 이어서 바꾸면 앞의 것이 끝난 뒤 마지막 것만 보낸다.
  Future<void> react(ChatMessage message, ChatReactionType? type) async {
    final id = message.id;
    final isSending = _reacting.containsKey(id);
    _reacting[id] = type;
    _showReactions();
    if (isSending) return;
    try {
      ChatReactionType? sent;
      do {
        sent = _reacting[id];
        await _repository.react(message, sent);
        if (!ref.mounted) return;
        _change(id, (_changed[id]?.reactions ?? _reactionsOfMessage(id)).react(sent));
      } while (_reacting[id] != sent);
    } on AppException {
      // 닫혔거나 상대가 나간 방일 수 있다
      if (ref.mounted) reloadDetail().ignore();
      rethrow;
    } finally {
      _reacting.remove(id);
      if (ref.mounted) _showReactions();
    }
  }

  @override
  void onConnected() => catchUp();

  /// 연결이 끊겼거나 앱이 뒤에 있던 동안의 것을 이어 받는다. 그동안 숨기거나 다시 보인 메시지와, 드나든 사람도 맞춘다.
  void catchUp() {
    // 처음 받는 중이면 다 받은 뒤에 한 번 더 받는다
    _recheck = true;
    if (_filled == null) {
      if (state.error != null) load();
      return;
    }
    _fillSoon();
    reloadDetail().ignore();
  }

  void _receive(ChatMessage message) {
    _highest = max(_highest, message.seq);
    // 숨겼다가 다시 보인 것이면 그동안 바뀐 공감이 메시지에 담겨 온다
    if (state.messages.any((it) => it.id == message.id && it.isNote)) _changed.remove(message.id);
    // 아직 받지 않은 이전 메시지를 숨긴 것이면 넘긴다. 끼워 넣으면 그 사이를 받지 못한다
    final first = state.messages.firstOrNull;
    if (first == null || message.seq >= first.seq) {
      state = state.copyWith(messages: _merge(state.messages, [message]), reactions: _reactionsAfter(const [], _order));
    }
    if (message.clientMessageId case final id?) {
      _setOutgoing([...state.outgoing.where((it) => it.clientMessageId != id)]);
    }
    final filled = _filled;
    if (filled == null) return;
    if (message.seq == filled + 1) {
      _filled = message.seq;
    } else if (message.seq > filled) {
      _fillSoon();
    }
  }

  /// 빠진 번호를 한 번 이어 받는다. 차단한 사람의 번호는 받아도 비어 있으므로 그 뒤로는 다시 묻지 않는다.
  void _fillSoon() => _filling ??= Timer(_fillDelay, () async {
    _filling = null;
    final filled = _filled;
    if (filled == null) return;
    final until = _highest;
    final first = _recheck ? state.messages.firstOrNull : null;
    _recheck = false;
    final since = _order;
    try {
      final page = await _repository.getMessages(
        _roomId,
        afterSeq: first == null ? filled : first.seq - 1,
        size: _maxPage,
      );
      if (!ref.mounted) return;
      // 오래 끊겨 많이 쌓였으면 최근 것부터 다시 보인다
      if (page.hasMore) {
        await reload();
      } else if (page.messages.isNotEmpty) {
        state = state.copyWith(
          messages: _merge(state.messages, page.messages),
          reactions: _reactionsAfter(page.messages, since),
        );
      }
      _filled = [_filled ?? 0, until, page.messages.lastOrNull?.seq ?? 0].reduce(max);
    } on AppException catch (error) {
      // 연결이 끊긴 것이면 다시 연결될 때 또 받는다
      if (ref.mounted) _closeIfGone(error);
    }
  });

  // 나갔거나 내보내진 방이다
  void _closeIfGone(AppException error) {
    if (error.statusCode == 404) state = ChatRoomState(error: error);
  }

  /// 이미 받는 중이면 그것을 기다린다.
  Future<void> loadOlder({int? size}) => _loadingOlder ??= _fetchOlder(size).whenComplete(() => _loadingOlder = null);

  Future<void> _fetchOlder(int? size) async {
    final first = state.messages.firstOrNull;
    if (!state.hasOlder || first == null) return;
    final since = _order;
    final page = await _repository.getMessages(_roomId, beforeSeq: first.seq, size: size);
    if (ref.mounted) {
      state = state.copyWith(
        messages: _merge(page.messages, state.messages),
        hasOlder: page.hasMore,
        reactions: _reactionsAfter(page.messages, since),
      );
    }
  }

  /// [seq]의 메시지까지 이전 것을 이어 받는다.
  Future<void> loadUntil(int seq) async {
    while (ref.mounted && state.hasOlder && state.messages.isNotEmpty && state.messages.first.seq > seq) {
      await loadOlder(size: _maxPage);
    }
  }

  void send(
    String content, {
    List<PickedFile> photos = const [],
    List<PickedFile> documents = const [],
    ChatReply? reply,
    Emoticon? emoticon,
  }) {
    final message = OutgoingMessage(
      clientMessageId: newId(),
      content: content,
      photos: photos,
      documents: documents,
      reply: reply,
      emoticon: emoticon,
    );
    _setOutgoing([...state.outgoing, message]);
    _queue(message);
  }

  void resend(OutgoingMessage message) {
    _update(message.copyWith(failed: false));
    _queue(message);
  }

  void discard(OutgoingMessage message) =>
      _setOutgoing([...state.outgoing.where((it) => it.clientMessageId != message.clientMessageId)]);

  // 쓴 차례대로 하나씩 보낸다
  void _queue(OutgoingMessage message) => _sending = _sending.then((_) => _deliver(message));

  Future<void> _deliver(OutgoingMessage message) async {
    var sent = message;
    try {
      final uploads = [
        for (final photo in message.photos) () => _repository.uploadPhoto(photo),
        for (final document in message.documents) () => _repository.uploadDocument(document),
      ];
      for (final upload in uploads.skip(message.uploadedIds.length)) {
        sent = sent.copyWith(uploadedIds: [...sent.uploadedIds, await upload()]);
      }
      final saved = await _repository.send(_roomId, sent);
      if (ref.mounted) _receive(saved);
    } catch (error) {
      if (!ref.mounted) return;
      _update(sent.copyWith(failed: true));
      // 연결이 안 된 것은 말풍선 아래에 적는다. 서버가 거절한 것은 까닭도 알려 주고, 나간 상대일 수 있어 방을 다시 받는다
      if (error case AppException(statusCode: final code?) when code < 500) {
        state = state.copyWith(rejection: (message: error.message, clientMessageId: message.clientMessageId));
        reloadDetail().ignore();
      }
    }
  }

  void _update(OutgoingMessage message) =>
      _setOutgoing([for (final it in state.outgoing) it.clientMessageId == message.clientMessageId ? message : it]);

  void _setOutgoing(List<OutgoingMessage> outgoing) {
    state = state.copyWith(outgoing: outgoing);
    if (outgoing.isEmpty) {
      _unsent?.close();
      _unsent = null;
    } else {
      _unsent ??= ref.keepAlive();
    }
  }

  /// 읽었다고 알리지 못하면 다음 메시지가 오거나 다시 열 때 또 알린다.
  Future<void> read(int seq) async {
    await _repository.read(_roomId, seq);
    if (ref.mounted) refreshChatRooms(ref);
  }

  /// 방을 나간다. 화면을 닫는 일은 부르는 쪽이 한다.
  Future<void> leave() async {
    await _repository.leave(_roomId);
    if (ref.mounted) refreshChatRooms(ref);
  }

  /// 공지로 고정한다. 바뀐 공지와 안내를 이어 받는다.
  Future<void> pin(ChatMessage message) async {
    await _repository.pin(message);
    if (ref.mounted) catchUp();
  }

  Future<void> unpin() async {
    await _repository.unpin(_roomId);
    if (ref.mounted) catchUp();
  }

  Future<void> setMuted({required bool muted}) async {
    await _repository.setMuted(_roomId, muted: muted);
    await reloadDetail();
    refreshChatRooms(ref);
  }

  Future<void> block(String participantId) async {
    await _repository.block(_roomId, participantId);
    await reload(blockedId: participantId);
    refreshChatRooms(ref);
  }

  /// 두 번 온 것은 하나만 두고 번호로 줄을 세운다.
  static List<ChatMessage> _merge(Iterable<ChatMessage> now, Iterable<ChatMessage> next) =>
      {for (final it in now) it.id: it, for (final it in next) it.id: it}.values.toList()
        ..sort((a, b) => a.seq.compareTo(b.seq));
}
