import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart' show openInvited, webUrl;
import '../../../../core/links/share_text.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/keep_awake.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../router/locations.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show askReport;
import '../../../game/presentation/game_labels.dart' show alertPath, eyePath, listPath, morePath, removePath;
import '../../../game/presentation/providers/game_nickname.dart';
import '../../../game/presentation/widgets/game_parts.dart';
import '../../../game/presentation/widgets/room_sheets.dart' show pickChatRoom;
import '../../data/repositories/quiz_repository.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../providers/quiz_room_provider.dart';
import '../quiz_labels.dart';
import '../widgets/quiz_answers.dart';
import '../widgets/quiz_join_sheet.dart';
import '../widgets/quiz_parts.dart';
import '../widgets/quiz_photo.dart';

const _lockPath =
    'M7 11h10a1 1 0 0 1 1 1v7a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1v-7a1 1 0 0 1 1-1ZM8.5 11V8a3.5 3.5 0 0 1 7 0v3';
const _flagPath = 'M6 20V5M6 5h12l-2.5 4L18 13H6';

const _hostRanks = 5;
const _finalRanks = 10;
const _nearRanks = 3;
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

enum _Action { invite, send, report, out, end, leave }

/// 함께 푸는 퀴즈 방. 로그인하지 않았거나 시작한 뒤에 왔으면 구경한다.
class QuizRoomPage extends ConsumerStatefulWidget {
  const QuizRoomPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<QuizRoomPage> createState() => _QuizRoomPageState();
}

class _QuizRoomPageState extends ConsumerState<QuizRoomPage> {
  late final _provider = quizRoomProvider(widget.id);
  bool _busy = false, _isOnTop = true;

  /// 이름을 이미 물은 로그인과 차례. 닫고 구경하면 다시 묻지 않는다.
  (String, int)? _askedFor;

  /// 고른 답과 그 문제(차례, 번호). [_sent]는 이미 낸 문제다.
  (int, int)? _pickedFor, _sent;
  String _picked = '';

  /// 보내지 못해 다시 보낼 때 같은 메시지로 남게 하는 값.
  final _messageIds = <(String, bool), String>{};

  QuizRoomNotifier get _notifier => ref.read(_provider.notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 다른 화면이 열리면 이 화면의 움직임이 멈춘다
    final isOnTop = TickerMode.valuesOf(context).enabled;
    if (isOnTop == _isOnTop) return;
    _isOnTop = isOnTop;
    _notifier.setOnTop(isOnTop);
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _leavePage() => context.canPop() ? context.pop() : context.go(quizzesPath);

  void _goHome() => openInvited(context, quizzesPath);

  void _onChanged(QuizRoomView? before, QuizRoomView now) {
    final room = now.room, old = before?.room;
    if (now.isGone) {
      if (old != null && !before!.isGone) _closeSheets();
      return;
    }
    if (room == null) return;
    // 시작하면 이름 묻는 창을, 한 번 더 풀면 앞 차례의 창을 닫는다
    if (old != null && (old.round != room.round || old.phase == QuizPhase.lobby && room.phase != QuizPhase.lobby)) {
      _closeSheets();
    }
    // 푸는 중에 나갔다 돌아온 사람은 다시 함께하는 것으로 알려야 "모두 냈는지"를 볼 때 기다린다
    if (old == null && room.isJoined && !room.isHost && room.isPlaying) {
      _act((repository) => repository.join(room.id, null));
    }
    if (room.phase == QuizPhase.lobby && !room.isJoined && !room.isHost) _askName(room);
  }

  Future<void> _askName(QuizRoom room) async {
    final token = ref.read(sessionStoreProvider).token;
    if (token == null || _askedFor == (token, room.round)) return;
    _askedFor = (token, room.round);
    await _join(room);
  }

  Future<void> _join(QuizRoom room) async {
    Me? me;
    String? nickname;
    await attempt(context, () async {
      me = await ref.read(meProvider.future);
      if (me case final me?) nickname = await firstNickname(me, maxLength: quizNicknameLength);
    });
    if (!mounted || !_isOnTop || nickname == null) return;
    if (ref.read(_provider).room?.phase != QuizPhase.lobby) return;
    await showAppBottomSheet<void>(
      context,
      builder: (_) => QuizJoinSheet(room: room, me: me!, nickname: nickname!),
    );
  }

  /// 방을 바꾸는 일을 하고, 되지 않았으면 지금의 방을 다시 받는다.
  Future<void> _act(Future<QuizRoom> Function(QuizRepository repository) action) => _run(() => _notifier.act(action));

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    if (!await attempt(context, action) && mounted) await _notifier.refresh();
    if (mounted) setState(() => _busy = false);
  }

  void _pick(QuizRoom room, String answer) => setState(() {
    _pickedFor = (room.round, room.question!.number);
    _picked = answer;
  });

  String _pickOf(QuizRoom room) => _pickedFor == (room.round, room.question?.number) ? _picked.trim() : '';

  bool _hasSent(QuizRoom room) => room.question?.myAnswer != null || _sent == (room.round, room.question?.number);

  Future<void> _submit(QuizRoom room) async {
    final number = room.question!.number, answer = _pickOf(room);
    if (_busy || _hasSent(room) || answer.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _run(() async {
      await _notifier.answer(number, answer);
      _sent = (room.round, number);
      await _notifier.refresh();
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: webUrl(quizRoomPath(widget.id))));
    if (mounted) showNotice(context, '링크를 복사했어요');
  }

  void _invite(QuizRoom room) => shareText('세종캠퍼스에서 함께 퀴즈를 풀어요. ${room.name}\n${webUrl(quizRoomPath(room.id))}');

  /// 채팅방에 방을, 끝났으면 마지막 순위를 남긴다.
  Future<void> _send(QuizRoom room) async {
    if (_busy) return;
    final isResult = room.phase == QuizPhase.finished;
    setState(() => _busy = true);
    final picked = await pickChatRoom(context, ref, title: '어느 채팅방에 ${isResult ? '남길까요' : '보낼까요'}?');
    if (!mounted) return;
    setState(() => _busy = false);
    if (picked == null) return;
    final key = (picked, isResult), messageId = _messageIds.putIfAbsent(key, newId);
    await _run(() async {
      await ref
          .read(quizRepositoryProvider)
          .share(widget.id, chatRoomId: picked, messageId: messageId, isResult: isResult);
      _messageIds.remove(key);
      if (mounted) showNotice(context, isResult ? '채팅방에 결과를 남겼어요' : '채팅방에 보냈어요');
    });
  }

  Future<void> _report() async {
    if (!ref.read(sessionStoreProvider).isLoggedIn) {
      await context.push(loginLocation());
      return;
    }
    final aboutQuiz = await showChoiceSheet<bool>(
      context,
      title: '무엇을 신고할까요?',
      choices: const [
        (value: true, label: '문제나 사진', detail: null),
        (value: false, label: '방 이름이나 사람 이름', detail: null),
      ],
    );
    if (aboutQuiz == null || !mounted) return;
    await askReport(
      context,
      (reason) => ref.read(quizRepositoryProvider).report(widget.id, reason.code, aboutQuiz: aboutQuiz),
    );
  }

  Future<void> _openMenu(QuizRoom room) async {
    final isLobby = room.phase == QuizPhase.lobby, isFinished = room.phase == QuizPhase.finished;
    final action = await showChoiceSheet<_Action>(
      context,
      title: '무엇을 할까요?',
      choices: [
        if (isLobby) (value: _Action.invite, label: '다른 앱으로 공유하기', detail: null),
        if (room.isJoined || room.isHost)
          (value: _Action.send, label: isFinished ? '채팅방에 결과 남기기' : '채팅방에 보내기', detail: null),
        if (!room.isHost) (value: _Action.report, label: '신고하기', detail: null),
        if (room.isHost && !isFinished) ...[
          (value: _Action.out, label: '잠깐 나가기', detail: '3분 안에 돌아오면 이어서 할 수 있어요'),
          (value: _Action.end, label: '퀴즈 마치기', detail: isLobby ? '방을 닫아요' : '지금까지의 순위를 보여 줘요'),
        ] else if (room.isJoined && !isFinished)
          (value: _Action.leave, label: '방에서 나가기', detail: null),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _Action.invite:
        _invite(room);
      case _Action.send:
        await _send(room);
      case _Action.report:
        await _report();
      case _Action.out || _Action.leave:
        await _leave(room);
      case _Action.end:
        await _end(room);
      case null:
    }
  }

  Future<void> _leave(QuizRoom room) async {
    final isLobby = room.phase == QuizPhase.lobby;
    final confirmed = await showConfirmDialog(
      context,
      title: room.isHost ? '잠깐 나갈까요?' : '방에서 나갈까요?',
      message: room.isHost
          ? '3분 안에 돌아오면 이어서 할 수 있어요. 3분이 지나면 ${isLobby ? '방이 닫혀요' : '지금까지의 순위로 마쳐요'}.'
          : isLobby
          ? '시작하기 전에는 다시 들어올 수 있어요.'
          : '이미 낸 답은 그대로 남아요. 퀴즈가 끝나기 전에 돌아오면 이어서 풀 수 있어요.',
      confirmLabel: '나가기',
    );
    if (!confirmed || !mounted) return;
    if (await attempt(context, _notifier.leave) && mounted) _leavePage();
  }

  Future<void> _end(QuizRoom room) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '퀴즈를 마칠까요?',
      message: room.phase == QuizPhase.lobby ? '방을 닫고, 들어온 사람에게 알려요.' : '지금까지의 순위를 모두에게 보여 줘요.',
      confirmLabel: '마치기',
    );
    if (confirmed && mounted) await _act((repository) => repository.end(widget.id));
  }

  void _closeSheets() {
    final mine = ModalRoute.of(context);
    if (mine != null && _isOnTop) Navigator.of(context, rootNavigator: true).popUntil((route) => route == mine);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_provider, _onChanged);
    final view = ref.watch(_provider), room = view.room;
    if (view.isGone) return _closed(room);
    if (room == null) {
      return BackScaffold(
        title: '퀴즈',
        onBack: context.canPop() ? null : _leavePage,
        body: view.failure == null
            ? const SkeletonForm()
            : MessageView.error(view.failure!, title: '방을 불러오지 못했어요', onRetry: _notifier.retry),
      );
    }
    final isFinished = room.phase == QuizPhase.finished, mustAsk = (room.isHost || room.isJoined) && !isFinished;
    return KeepAwake(
      child: BackScaffold(
        title: room.name,
        subtitle: _about(room),
        onBack: mustAsk ? () => _leave(room) : (context.canPop() ? null : _leavePage),
        actions: [
          IconButton(tooltip: '방 더 보기', onPressed: () => _openMenu(room), icon: const LineIcon(morePath, size: 20)),
        ],
        body: _body(view, room),
      ),
    );
  }

  String? _about(QuizRoom room) {
    final rule = nameRule(isNicknameAllowed: room.isNicknameAllowed), count = room.questionCount;
    return switch (room.phase) {
      QuizPhase.lobby when room.isHost =>
        '${room.quizTitle} · $count문제 · $rule · ${room.hostPlays ? '나도 풀어요' : '나는 진행만 해요'}',
      QuizPhase.lobby => '${room.playerCount}명이 들어왔어요 · $rule',
      QuizPhase.finished when room.completedCount == 0 => null,
      QuizPhase.finished => room.completedCount < count ? '${room.completedCount}문제까지 풀었어요' : '$count문제를 다 풀었어요',
      _ => ['${room.question!.number}번 문제', '전체 $count문제', if (room.isHost) room.question!.kind.label].join(' · '),
    };
  }

  Widget _body(QuizRoomView view, QuizRoom room) {
    if (view.lostUntil case final until? when room.isHost) {
      return QuizGone(
        icon: alertPath,
        title: '연결이 끊겼어요',
        message: Countdown(
          until: until,
          now: _notifier.now,
          builder: (_, left) => Text(keepWords('다시 잇고 있어요. ${waitText(left)} 안에 이어지면 그대로 진행할 수 있어요.')),
        ),
        actionLabel: '다시 잇기',
        onAction: _notifier.refresh,
      );
    }
    if (room.phase == QuizPhase.finished && room.completedCount == 0) {
      return QuizGone(
        icon: _flagPath,
        title: '퀴즈를 마쳤어요',
        message: Text(keepWords('${stoppedText(room.finish)}. 정답까지 본 문제가 있으면 순위가 나와요.')),
        actionLabel: room.isHost ? '한 번 더 풀기' : '퀴즈로 가기',
        onAction: !room.isHost ? _goHome : (_busy ? null : () => _act((repository) => repository.again(room.id))),
      );
    }
    final (children, footer) = switch (room.phase) {
      QuizPhase.lobby => room.isHost ? _hostLobby(room) : _lobby(room),
      QuizPhase.ready => (const <Widget>[], const <Widget>[]),
      QuizPhase.question => _question(view, room),
      QuizPhase.reveal => _reveal(room),
      _ => room.isHost ? _hostFinal(room) : _final(room),
    };
    final strips = [?_watching(room), ?_trouble(view, room)];
    if (room.phase == QuizPhase.ready) {
      return Column(
        children: [
          const SizedBox(height: AppSpace.s8),
          ...strips,
          Expanded(child: _ready(room)),
        ],
      );
    }
    return GameLayout(
      // 다른 단계로 넘어가면 맨 위부터 보인다
      key: ValueKey((room.round, room.phase, room.question?.number)),
      footer: footer,
      children: [
        ...strips,
        Padding(
          padding: _side,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ],
    );
  }

  Widget? _watching(QuizRoom room) {
    if (room.isJoined || room.isHost || room.phase == QuizPhase.finished) return null;
    final isLoggedIn = ref.watch(sessionTokenProvider) != null;
    return RoomStrip(
      icon: eyePath,
      text: room.phase != QuizPhase.lobby
          ? '이미 시작해서 구경하고 있어요. 다음 방에서 함께 풀 수 있어요'
          : '구경하고 있어요. ${isLoggedIn ? '이름을 정하면' : '로그인하면'} 함께할 수 있어요',
    );
  }

  Widget? _trouble(QuizRoomView view, QuizRoom room) {
    if (view.lostUntil != null) return const RoomStrip(icon: alertPath, text: '연결이 끊겼어요. 다시 잇고 있어요');
    final deadline = view.hostDeadline;
    if (deadline == null || room.isHost || room.phase == QuizPhase.finished) return null;
    final end = room.phase == QuizPhase.lobby ? '방이 닫혀요' : '지금까지의 순위로 마쳐요';
    return Countdown(
      until: deadline,
      now: _notifier.now,
      builder: (_, left) =>
          RoomStrip(icon: alertPath, text: '방장을 기다리고 있어요. ${waitText(left)} 안에 돌아오지 않으면 $end', isLive: false),
    );
  }

  Widget _people(QuizRoom room) => Wrap(
    spacing: AppSpace.s8,
    runSpacing: AppSpace.s8,
    children: [
      for (final it in room.players) PlayerTag(name: it.name, detail: it.detail, isHost: it.isHost, isMe: it.isMe),
    ],
  );

  Widget _heading(String text, {String note = ''}) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s24, bottom: AppSpace.s10),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            text: text,
            style: textTheme.titleLarge,
            children: [if (note.isNotEmpty) TextSpan(text: '  $note', style: textTheme.bodyMedium)],
          ),
        ),
      ),
    );
  }

  (List<Widget>, List<Widget>) _hostLobby(QuizRoom room) {
    final textTheme = Theme.of(context).textTheme;
    final isAlone = room.playerCount <= (room.hostPlays ? 1 : 0);
    return (
      [
        Center(
          child: SizedBox(
            width: 176,
            child: FittedBox(child: QrCode(webUrl(quizRoomPath(room.id)), label: '방으로 들어오는 QR')),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        MergeSemantics(
          child: Column(
            children: [
              Text('방 코드', style: textTheme.bodyMedium),
              Text(
                room.code,
                // 한 글자씩 읽어야 옮겨 적을 수 있다
                semanticsLabel: room.code.split('').join(' '),
                style: textTheme.headlineMedium?.copyWith(fontSize: 40, letterSpacing: 5),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            AppChip(label: '다른 앱으로 공유하기', selected: false, onTap: () => _invite(room)),
            AppChip(label: '링크 복사하기', selected: false, onTap: _copy),
            AppChip(label: '채팅방에 보내기', selected: false, onTap: () => _send(room)),
          ],
        ),
        _heading('${room.playerCount}명이 들어왔어요', note: '100명까지'),
        _people(room),
      ],
      [
        GameHint(isAlone ? '한 명이라도 들어오면 시작할 수 있어요' : '시작하면 새로 들어올 수 없어요', center: true),
        AppButton(
          label: '퀴즈 시작하기',
          onPressed: _busy || isAlone ? null : () => _act((repository) => repository.next(room.id, 0)),
        ),
      ],
    );
  }

  (List<Widget>, List<Widget>) _lobby(QuizRoom room) {
    final textTheme = Theme.of(context).textTheme;
    final isLoggedIn = ref.watch(sessionTokenProvider) != null;
    return (
      [
        Semantics(header: true, child: Text(keepWords(room.quizTitle), style: textTheme.headlineMedium)),
        Text('${room.questionCount}문제를 한 문제씩 함께 풀어요', style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15)),
        _heading('함께하는 사람'),
        _people(room),
      ],
      [
        if (room.isJoined)
          const _FootNote('방장이 시작하면 첫 문제가 나와요')
        else if (isLoggedIn)
          AppButton(label: '함께하기', onPressed: () => _join(room))
        else
          AppButton(label: '로그인하고 함께하기', onPressed: () => context.push(loginLocation())),
      ],
    );
  }

  Widget _ready(QuizRoom room) {
    final textTheme = Theme.of(context).textTheme, question = room.question!;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Text('${question.number}번 문제가 곧 나와요', style: textTheme.headlineMedium),
            Countdown(
              until: question.startsAt,
              now: _notifier.now,
              builder: (context, left) => Text(
                '${secondsLeft(left).clamp(1, 3)}',
                style: textTheme.headlineMedium?.copyWith(fontSize: 96, height: 1.2, color: context.colors.fgBrand),
              ),
            ),
            Text('${question.kind.label} · ${question.seconds}초', style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  (List<Widget>, List<Widget>) _question(QuizRoomView view, QuizRoom room) {
    final question = room.question!, textTheme = Theme.of(context).textTheme;
    final hasSent = _hasSent(room), pick = _pickOf(room), answer = question.myAnswer ?? pick;
    final submit = ('제출하기', _busy || pick.isEmpty ? null : () => _submit(room));
    return (
      [
        QuizTimer(seconds: question.seconds, until: question.endsAt, now: _notifier.now),
        const SizedBox(height: AppSpace.s14),
        Text(keepWords(question.text), style: textTheme.headlineMedium?.copyWith(fontSize: 24, height: 1.4)),
        const SizedBox(height: AppSpace.s16),
        if (question.imagePath case final path?) ...[
          QuizPhoto(path, key: ValueKey(path), height: 200),
          const SizedBox(height: AppSpace.s16),
        ],
        if (question.kind != QuizKind.short)
          QuizAnswers(
            question: question,
            picked: room.isJoined ? answer : '',
            isSent: room.isJoined && hasSent,
            onPick: room.isJoined && !hasSent ? (value) => _pick(room, value) : null,
          )
        else if (!room.isJoined)
          Text(keepWords('함께 푸는 사람들이 답을 적고 있어요'), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15))
        else if (hasSent)
          QuizSentAnswer(answer)
        else ...[
          _ShortField(
            key: ValueKey((room.round, question.number)),
            onChanged: (text) => _pick(room, text),
            onSubmitted: () => _submit(room),
          ),
          const SizedBox(height: AppSpace.s8),
          const GameHint('띄어쓰기와 대소문자는 달라도 맞아요'),
        ],
      ],
      [
        if (room.isHost) ...[
          GameHint('${view.playerCount}명 중 ${view.answeredCount}명이 답을 냈어요', center: true),
          if (room.isJoined && hasSent) const _FootNote('', strong: '제출했어요'),
          _Pair((
            '지금 마감하기',
            _busy ? null : () => _act((repository) => repository.stop(room.id, question.number)),
          ), room.isJoined && !hasSent ? submit : null),
        ] else if (room.isJoined)
          hasSent
              ? const _FootNote(' 모두 내면 정답이 나와요', strong: '제출했어요.', isTall: true)
              : AppButton(label: submit.$1, onPressed: submit.$2),
      ],
    );
  }

  (List<Widget>, List<Widget>) _reveal(QuizRoom room) {
    final reveal = room.reveal!, mine = room.mine, isRight = reveal.isMyAnswerRight == true;
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final isLast = reveal.number == room.questionCount, isPlayer = room.isJoined && !room.isHost;
    final hadPicked = _pickedFor == (room.round, reveal.number) && _picked.trim().isNotEmpty;
    final verdict = isRight
        ? '맞혔어요'
        : reveal.myAnswer != null
        ? '아쉬워요'
        : (room.isHost ? '제출한 답이 없어요' : '시간이 끝났어요');
    return (
      [
        if (isPlayer) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              verdict,
              style: textTheme.headlineMedium?.copyWith(fontSize: 30, color: isRight ? colors.fgPositive : null),
            ),
          ),
          Text(
            keepWords(
              isRight
                  ? '${secondsText(reveal.myMillis!)} 만에 풀었어요'
                  : reveal.myAnswer != null
                  ? '정답과 해설을 확인해 보세요'
                  : hadPicked
                  ? '고른 답은 ‘제출하기’를 눌러야 낼 수 있어요'
                  : '다음 문제는 시간 안에 답을 내 보세요',
            ),
            style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15),
          ),
          const SizedBox(height: AppSpace.s12),
        ],
        Text(keepWords(reveal.text), style: textTheme.titleLarge?.copyWith(fontWeight: AppFont.extraBold)),
        const SizedBox(height: AppSpace.s12),
        if (reveal.imagePath case final path?) ...[
          QuizPhoto(path, key: ValueKey(path), height: 110),
          const SizedBox(height: AppSpace.s16),
        ],
        QuizOutcome(question: reveal, counts: reveal.counts!),
        QuizExplanation(reveal.explanation),
        _heading(isPlayer && mine != null ? '지금 ${mine.rank}위예요' : '지금 순위'),
        QuizRanks(
          room.isHost
              ? [...room.ranking.take(_hostRanks)]
              : (room.isJoined ? room.nearMe(_nearRanks) : [...room.ranking.take(_nearRanks)]),
          showsChange: reveal.number > 1,
        ),
      ],
      [
        if (room.isHost) ...[
          GameHint('${room.playerCount}명 중 ${reveal.counts!.correct}명이 맞혔어요', center: true),
          if (room.isJoined && mine != null)
            _FootNote('', strong: '$verdict · 지금 ${mine.rank}위예요', color: isRight ? colors.fgPositive : null),
          AppButton(
            label: isLast ? '마지막 순위 보기' : '다음 문제로',
            onPressed: _busy ? null : () => _act((repository) => repository.next(room.id, reveal.number)),
          ),
        ] else
          _FootNote(isLast ? '방장이 넘기면 마지막 순위가 나와요' : '방장이 넘기면 다음 문제가 나와요', isTall: true),
      ],
    );
  }

  (List<Widget>, List<Widget>) _hostFinal(QuizRoom room) {
    final textTheme = Theme.of(context).textTheme, done = room.completedCount;
    return (
      [
        Semantics(header: true, child: Text('마지막 순위예요', style: textTheme.headlineMedium)),
        Text(
          keepWords(switch (room.finish) {
            QuizFinish.hostLost => '3분이 지나 $done문제까지의 순위로 마쳤어요',
            QuizFinish.hostEnded => '$done문제까지 풀고 마쳤어요',
            _ => '${room.playerCount}명이 ${room.questionCount}문제를 함께 풀었어요',
          }),
          style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15),
        ),
        QuizPodium(room.ranking),
        QuizRanks([...room.ranking.skip(3).take(_finalRanks - 3)]),
      ],
      [
        _Pair(
          ('문제마다 결과 보기', () => context.push(quizResultPath(room.id, room.round))),
          ('한 번 더 풀기', _busy ? null : () => _act((repository) => repository.again(room.id))),
        ),
      ],
    );
  }

  (List<Widget>, List<Widget>) _final(QuizRoom room) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final early = stoppedText(room.finish), mine = room.mine;
    return (
      [
        if (early.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s14),
            child: GameHint('$early. 지금까지의 순위예요'),
          ),
        if (room.isJoined && mine != null)
          QuizMyRank(mine: mine, playerCount: room.playerCount, name: mine.name)
        else
          Semantics(header: true, child: Text('마지막 순위예요', style: textTheme.headlineMedium)),
        QuizPodium(room.ranking),
        _heading(room.isJoined ? '내가 낸 답' : '나온 문제'),
        for (final it in room.results) ...[
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              child: Row(
                spacing: AppSpace.s14,
                children: [
                  LineIcon(
                    !room.isJoined ? listPath : (it.isMyAnswerRight == true ? checkPath : removePath),
                    color: it.isMyAnswerRight == true ? colors.fgPositive : colors.fgSubtle,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords(it.text), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                        Text(
                          keepWords(
                            [
                              '정답 ${sayAnswers(it)}',
                              if (room.isJoined && it.isMyAnswerRight != true)
                                it.myAnswer == null ? '답을 내지 않았어요' : '내 답 ${sayAnswer(it, it.myAnswer!)}',
                            ].join(' · '),
                          ),
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
        ],
      ],
      [
        if (room.isJoined)
          _Pair(
            ('결과 남기기', _busy ? null : () => _send(room)),
            ('해설 다시 보기', () => context.push(quizResultPath(room.id, room.round))),
          )
        else
          AppButton(label: '퀴즈로 가기', onPressed: _goHome),
      ],
    );
  }

  /// 닫혔거나 사라진 방. 관리자가 닫은 까닭은 방장에게만 온다.
  Widget _closed(QuizRoom? room) {
    final isHost = room?.isHost ?? false, finish = room?.finish, isOver = finish == QuizFinish.completed;
    final message = room?.closeReason != null
        ? '까닭: ${room!.closeReason}'
        : switch (finish) {
            QuizFinish.completed => '퀴즈가 끝나고 하루가 지나 방이 닫혔어요. 순위와 해설은 지난 결과에 있어요.',
            QuizFinish.hostLost =>
              isHost ? '3분이 지나 방이 닫혔어요. 같은 퀴즈로 언제든 다시 열 수 있어요.' : '방장이 돌아오지 않아 방이 닫혔어요. 새 방이 열리면 다시 들어올 수 있어요.',
            QuizFinish.hostEnded => isHost ? '방을 닫았어요. 같은 퀴즈로 언제든 다시 열 수 있어요.' : '방장이 방을 닫았어요. 새 방이 열리면 다시 들어올 수 있어요.',
            null => '새 방이 열리면 다시 들어올 수 있어요.',
          };
    return BackScaffold(
      title: '퀴즈',
      onBack: context.canPop() ? null : _leavePage,
      body: QuizGone(
        icon: _lockPath,
        title: '닫힌 방이에요',
        message: Text(keepWords(message)),
        actionLabel: isOver ? '지난 결과 보기' : (isHost ? '내 퀴즈 보기' : '퀴즈로 가기'),
        onAction: isOver ? () => context.pushReplacement(quizResultsPath) : _goHome,
      ),
    );
  }
}

/// 단답형의 답. 문제마다 새로 만든다.
class _ShortField extends StatefulWidget {
  const _ShortField({super.key, required this.onChanged, required this.onSubmitted});

  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<_ShortField> createState() => _ShortFieldState();
}

class _ShortFieldState extends State<_ShortField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '답',
    child: AppTextField(
      hint: '답을 적어 주세요',
      controller: _text,
      maxLength: quizAnswerLength,
      textInputAction: TextInputAction.send,
      onChanged: widget.onChanged,
      onSubmitted: (_) => widget.onSubmitted(),
    ),
  );
}

/// 아래 버튼 자리의 안내. [strong]은 앞에 진하게 적는다.
class _FootNote extends StatelessWidget {
  const _FootNote(this.text, {this.strong = '', this.color, this.isTall = false});

  final String text;
  final String strong;
  final Color? color;

  /// 버튼이 없는 자리면 버튼만큼 비운다.
  final bool isTall;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: isTall ? AppSpace.s14 : 0),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: keepWords(strong),
              style: TextStyle(fontWeight: AppFont.bold, color: color ?? context.colors.fgNeutral),
            ),
            TextSpan(text: keepWords(text)),
          ],
        ),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16),
      ),
    ),
  );
}

typedef _Act = (String label, VoidCallback? onPressed);

/// 나란히 놓는 버튼. [main]이 없으면 하나로 폭을 채운다. 큰 글자에서는 이름이 끊기지 않게 위아래로 놓는다.
class _Pair extends StatelessWidget {
  const _Pair(this.side, this.main);

  final _Act side;
  final _Act? main;

  @override
  Widget build(BuildContext context) {
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final buttons = [
      for (final (label, onPressed) in [side, ?main])
        AppButton(label: keepWords(label), neutral: label == side.$1, compact: main != null, onPressed: onPressed),
    ];
    return isLarge || main == null
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: [...buttons.reversed])
        : Row(
            spacing: AppSpace.s8,
            children: [for (final button in buttons) Expanded(child: button)],
          );
  }
}
