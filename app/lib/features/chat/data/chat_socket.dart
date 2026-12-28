import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import '../domain/entities/chat.dart';
import 'models/chat_models.dart';

const _heartbeat = Duration(seconds: 10);

// 이 안에 이어지지 않으면 끊고 다시 한다
const _connectTimeout = Duration(seconds: 15);
const _maxDelaySeconds = 30;

/// 실시간으로 온 메시지와, 연결되거나 다시 연결된 때를 듣는다.
abstract interface class ChatListener {
  void onMessage(ChatMessage message);

  /// 보고 있는 방에서 누가 읽었다.
  void onRead(ChatRead read);

  /// 보고 있는 방의 메시지에 공감이 바뀌었다.
  void onReaction(ChatReactionChange change);

  /// 끊긴 동안의 것은 오지 않으므로 듣는 쪽이 이어 받는다.
  void onConnected();
}

/// 채팅의 실시간 연결. 모든 방의 메시지가 회원마다 하나인 채널로 온다.
class ChatSocket {
  ChatSocket({required this._url, required this._memberId, required this._headers});

  final String _url;
  final String _memberId;

  /// 연결할 때마다 지금의 로그인 쿠키를 읽는다.
  final Map<String, String> Function() _headers;

  final _listeners = <ChatListener>{};
  final _random = Random();
  StompClient? _client;
  Timer? _timer;
  int _failures = 0;

  void addListener(ChatListener listener) => _listeners.add(listener);

  void removeListener(ChatListener listener) => _listeners.remove(listener);

  void open() {
    if (_client != null || _timer != null) return;
    _failures = 0;
    _connect();
  }

  void close() {
    _timer?.cancel();
    _timer = null;
    final client = _client;
    _client = null;
    try {
      client?.deactivate();
    } on StompBadStateException {
      // 이미 끊긴 연결이라 끊는다고 알릴 수 없다. 정리는 라이브러리가 이어서 한다
    }
  }

  void _connect() {
    late final StompClient client;
    // 앞선 연결이 늦게 끊겨도 지금 연결을 건드리지 않게 자기 것인지 본다
    void lost() {
      if (_client == client) _retry();
    }

    client = StompClient(
      config: StompConfig(
        url: _url,
        webSocketConnectHeaders: _headers(),
        heartbeatOutgoing: _heartbeat,
        heartbeatIncoming: _heartbeat,
        connectionTimeout: _connectTimeout,
        // 간격을 늘려 가며 다시 하려고 라이브러리의 것은 끈다
        reconnectDelay: Duration.zero,
        onConnect: (_) {
          if (_client != client) return;
          _timer?.cancel();
          _timer = null;
          _failures = 0;
          client.subscribe(destination: '/topic/sejong-campus.chat.$_memberId', callback: _receive);
          client.subscribe(destination: '/topic/sejong-campus.chat-read.$_memberId', callback: _receiveRead);
          client.subscribe(destination: '/topic/sejong-campus.chat-reaction.$_memberId', callback: _receiveReaction);
          for (final listener in [..._listeners]) {
            listener.onConnected();
          }
        },
        onWebSocketError: (_) => lost(),
        onWebSocketDone: lost,
        onStompError: (_) => lost(),
      ),
    );
    _client = client;
    _timer = Timer(_connectTimeout, lost);
    client.activate();
  }

  // 서버가 다시 켜질 때 모두 한꺼번에 몰리지 않게 간격을 흩고, 실패할 때마다 두 배로 늘린다
  void _retry() {
    close();
    final seconds = min(_maxDelaySeconds, 1 << min(_failures++, 5));
    _timer = Timer(Duration(milliseconds: (seconds * 1000 * (.5 + _random.nextDouble())).round()), _connect);
  }

  void _receive(StompFrame frame) {
    final message = chatMessageFromJson(jsonDecode(frame.body!) as Map<String, dynamic>);
    for (final listener in [..._listeners]) {
      listener.onMessage(message);
    }
  }

  void _receiveRead(StompFrame frame) {
    final read = chatReadFromJson(jsonDecode(frame.body!) as Map<String, dynamic>);
    for (final listener in [..._listeners]) {
      listener.onRead(read);
    }
  }

  void _receiveReaction(StompFrame frame) {
    final change = chatReactionChangeFromJson(jsonDecode(frame.body!) as Map<String, dynamic>);
    for (final listener in [..._listeners]) {
      listener.onReaction(change);
    }
  }
}
