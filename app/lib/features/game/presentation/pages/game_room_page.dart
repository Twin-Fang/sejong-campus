import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart' show openInvited;
import '../../../../core/network/dio_provider.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../router/locations.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../chat/chat_providers.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/chat_labels.dart' show roomName;
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show askReport;
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import '../game_sound.dart';
import '../providers/game_nickname.dart';
import '../providers/game_room_provider.dart';
import '../save_result.dart';
import '../widgets/game_parts.dart';
import '../widgets/game_stage.dart';
import '../widgets/room_sheets.dart';

enum _Action { send, report, leave }

/// 같이 하는 방. 로그인하지 않았거나 들어오지 않았으면 구경한다.
class GameRoomPage extends ConsumerStatefulWidget {
  const GameRoomPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<GameRoomPage> createState() => _GameRoomPageState();
}

class _GameRoomPageState extends ConsumerState<GameRoomPage> {
  late final _provider = gameRoomProvider(widget.id);
  bool _busy = false, _isOnTop = true;

  /// 이름을 이미 물은 로그인. 닫고 구경하면 다시 묻지 않는다.
  String? _askedFor;

  /// 보내지 못해 다시 보낼 때 같은 메시지로 남게 하는 값.
  final _messageIds = <(String, int?), String>{};

  GameRoomNotifier get _notifier => ref.read(_provider.notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 다른 화면이 열리면 이 화면의 움직임이 멈춘다
    final isOnTop = TickerMode.valuesOf(context).enabled;
    if (isOnTop == _isOnTop) return;
    _isOnTop = isOnTop;
    _notifier.setOnTop(isOnTop);
  }

  void _leavePage() => context.canPop() ? context.pop() : context.go(gamesPath);

  /// 링크로 들어온 학생에게 방에서 쓸 이름을 한 번 묻는다.
  Future<void> _askName() async {
    final token = ref.read(sessionStoreProvider).token;
    if (token == null || _askedFor == token) return;
    _askedFor = token;
    await _join();
  }

  Future<void> _join() async {
    Me? me;
    String? nickname;
    await attempt(context, () async {
      me = await ref.read(meProvider.future);
      if (me case final me?) nickname = await firstNickname(me);
    });
    if (!mounted || !_isOnTop || nickname == null) return;
    await showAppBottomSheet<void>(
      context,
      builder: (_) => JoinSheet(roomId: widget.id, me: me!, nickname: nickname!),
    );
  }

  Future<void> _act(Future<void> Function() action) async {
    setState(() => _busy = true);
    // 그사이 방장이 바뀌었거나 다른 게임이 됐으면 화면도 맞춘다
    if (!await attempt(context, action) && mounted) await _notifier.refresh();
    if (mounted) setState(() => _busy = false);
  }

  void _change(GameRoom room, GameType game, {bool? people}) => _act(
    () => _notifier.changeSetup(game, (
      lunch: room.setup!.lunch,
      outcomes: room.setup!.outcomes,
      people: people ?? room.setup!.people,
      items: room.setup!.items,
    )),
  );

  Future<void> _editSetup(GameRoom room) => showAppBottomSheet<void>(context, builder: (_) => SetupSheet(room: room));

  Future<void> _invite(GameRoom room) async {
    final toChat = await showAppBottomSheet<bool>(context, builder: (_) => InviteSheet(room: room));
    if (toChat ?? false) await _share();
  }

  /// 채팅방에 방을, [number]가 있으면 그 번째 결과를 남긴다.
  Future<void> _share([int? number]) async {
    if (_busy) return;
    List<ChatRoom>? found;
    await _act(() async => found = await ref.read(chatRepositoryProvider).getRooms(null));
    if (!mounted || found == null) return;
    final rooms = [...found!.where((it) => !it.closed)];
    if (rooms.isEmpty) return showNotice(context, '친구나 팀과 채팅을 시작하면 여기에서 고를 수 있어요.', kind: NoticeKind.info);
    final picked = await showChoiceSheet<String>(
      context,
      title: '어느 채팅방에 ${number == null ? '보낼까요' : '남길까요'}?',
      choices: [for (final room in rooms) (value: room.id, label: roomName(room), detail: '${room.memberCount}명')],
    );
    if (picked == null || !mounted) return;
    final messageId = _messageIds.putIfAbsent((picked, number), newId);
    await _act(() async {
      await ref.read(gameRepositoryProvider).share(widget.id, chatRoomId: picked, messageId: messageId, number: number);
      _messageIds.remove((picked, number));
      if (mounted) showNotice(context, number == null ? '채팅방에 보냈어요' : '채팅방에 결과를 남겼어요');
    });
  }

  Future<void> _openMenu(GameRoom room) async {
    final action = await showChoiceSheet<_Action>(
      context,
      title: '무엇을 할까요?',
      choices: [
        if (room.isJoined) (value: _Action.send, label: '채팅방에 보내기', detail: null),
        (value: _Action.report, label: '신고하기', detail: '확인하고 방을 닫을 수 있어요'),
        if (room.isJoined) (value: _Action.leave, label: '방에서 나가기', detail: null),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.send:
        await _share();
      case _Action.report when !ref.read(sessionStoreProvider).isLoggedIn:
        await context.push(loginLocation());
      case _Action.report:
        await askReport(context, (reason) => ref.read(gameRepositoryProvider).report(widget.id, reason.code));
      case _Action.leave:
        await _leave(room);
    }
  }

  Future<void> _leave(GameRoom room) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '방에서 나갈까요?',
      message: room.isHost ? '방장이 나가면 다음으로 먼저 들어온 사람이 방장이 돼요.' : '코드나 링크로 언제든 다시 들어올 수 있어요.',
      confirmLabel: '나가기',
    );
    if (!confirmed || !mounted) return;
    if (!await attempt(context, _notifier.leave) || !mounted) return;
    showNotice(context, '방에서 나왔어요', kind: NoticeKind.undone);
    _leavePage();
  }

  /// 방이 닫히면 열어 둔 창도 닫는다.
  void _closeSheets() {
    final mine = ModalRoute.of(context);
    if (mine != null && _isOnTop) Navigator.of(context, rootNavigator: true).popUntil((route) => route == mine);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_provider, (before, now) {
      if (now.isGone) {
        if (before?.room != null && !(before?.isGone ?? false)) _closeSheets();
      } else if (now.room != null && !now.room!.isJoined) {
        _askName();
      }
    });
    final view = ref.watch(_provider), room = view.room;
    if (view.isGone) return _Closed(reason: room?.closeReason, onBack: _leavePage);
    return BackScaffold(
      title: room == null ? '미니게임' : room.name,
      subtitle: room == null
          ? null
          : ['${room.players.length}명이 함께해요', if (view.watcherCount > 0) '${view.watcherCount}명이 구경해요'].join(' · '),
      onBack: context.canPop() ? null : _leavePage,
      actions: [
        if (room != null) const GameSoundButton(),
        if (room != null && room.isJoined)
          IconButton(tooltip: '친구 부르기', onPressed: () => _invite(room), icon: const LineIcon(plusPath)),
        if (room != null)
          IconButton(tooltip: '방 더 보기', onPressed: () => _openMenu(room), icon: const LineIcon(morePath, size: 20)),
      ],
      body: room != null
          ? _playing(context, view, room)
          : view.failure == null
          ? const _RoomSkeleton()
          : MessageView.error(view.failure!, title: '방을 불러오지 못했어요', onRetry: _notifier.retry),
    );
  }

  Widget _playing(BuildContext context, GameRoomView view, GameRoom room) {
    final setup = room.setup!, spin = room.spin, game = room.game;
    final isLunch = game == GameType.lunch;
    final groups = isLunch ? ref.watch(gameFoodsProvider(setup.lunch.cafeteria)).value : null;
    final foods = candidatesOf(groups ?? const [], setup.lunch), names = [for (final it in room.players) it.name];
    final items = setup.people ? [for (final name in names) (name: name, weight: 1)] : setup.items;
    final result = view.isTurning ? null : spin?.result;
    final problem = isLunch
        ? (groups != null && foods.length < minChoices ? '고를 음식을 두 가지 이상 남겨 주세요.' : null)
        : ((game == GameType.ladder ? names : items).length < minChoices ? '두 명부터 할 수 있어요. 친구를 불러 보세요.' : null);
    final isLoggedIn = ref.watch(sessionTokenProvider) != null;
    final history = room.history.where((it) => it.number <= view.shownNumber);
    return GameLayout(
      footer: _footer(room, view, problem, isLoggedIn: isLoggedIn),
      children: [
        if (view.isLost)
          const _Strip(icon: alertPath, text: '연결이 끊겼어요. 다시 잇고 있어요')
        else if (!room.isJoined)
          _Strip(icon: eyePath, text: '구경하고 있어요. ${isLoggedIn ? '이름을 적으면' : '로그인하면'} 함께할 수 있어요'),
        if (room.isHost) _gameTabs(room, isLocked: view.isTurning || _busy),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: GameStage(
            key: ValueKey(game),
            game: game,
            result: spin?.result,
            idle: (foods: foods, names: names, items: items),
            motion: view.motion,
            onDone: _notifier.finish,
          ),
        ),
        ResultView(game: game, result: result, number: spin?.number),
        if (room.isHost && !view.isTurning) ..._setupRows(room, groups == null ? null : foods.length),
        if (room.isJoined && result != null) ...[
          GameRow(icon: talkPath, label: '채팅방에 결과 남기기', onTap: _busy ? null : () => _share(spin!.number)),
          GameRow(
            icon: savePath,
            label: '결과를 이미지로 저장하기',
            onTap: () => saveResult(context, game, result, room: (name: room.name, number: spin!.number)),
          ),
        ],
        const _Title('함께하는 사람'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [for (final player in room.players) _PlayerTag(player)],
          ),
        ),
        if (history.isNotEmpty) ...[const _Title('지금까지 나온 결과'), for (final past in history) _PastRow(past)],
      ],
    );
  }

  Widget _gameTabs(GameRoom room, {required bool isLocked}) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
    child: IgnorePointer(
      ignoring: isLocked,
      child: Opacity(
        opacity: isLocked ? .5 : 1,
        child: AppLineTabs(
          options: [for (final game in GameType.values) (game, game.short)],
          selected: room.game,
          onSelect: (game) => _change(room, game),
        ),
      ),
    ),
  );

  /// 방장만 보는, 고를 것을 바꾸는 줄. [foodCount]는 고를 음식의 수이고 받는 중이면 null이다.
  List<Widget> _setupRows(GameRoom room, int? foodCount) {
    final setup = room.setup!;
    final isWheel = room.game == GameType.wheel;
    return [
      if (isWheel)
        GameRow(
          icon: peoplePath,
          label: setup.people ? '방에 있는 사람으로 돌려요' : '적은 항목으로 돌려요',
          detail: setup.people ? '누르면 항목을 적어 돌릴 수 있어요' : '누르면 사람으로 바꿀 수 있어요',
          onTap: _busy
              ? null
              : setup.people && setup.items.isEmpty
              ? () => _editSetup(room)
              : () => _change(room, room.game, people: !setup.people),
        ),
      if (!isWheel || !setup.people)
        GameRow(
          icon: room.game == GameType.lunch ? mealPath : listPath,
          label: switch (room.game) {
            GameType.lunch => '메뉴 고르기',
            GameType.ladder => '결과 고치기',
            GameType.wheel => '항목 고치기',
          },
          detail: switch (room.game) {
            GameType.lunch =>
              '${setup.lunch.cafeteria ? '오늘의 교내 식당' : '음식 종류'}${foodCount == null ? '' : ' · $foodCount가지'}',
            GameType.ladder => {...outcomesFor(room.players.length, setup.outcomes)}.join(', '),
            GameType.wheel => [for (final item in setup.items) item.name].join(', '),
          },
          onTap: _busy ? null : () => _editSetup(room),
        ),
    ];
  }

  List<Widget> _footer(GameRoom room, GameRoomView view, String? problem, {required bool isLoggedIn}) {
    final game = room.game;
    if (room.isHost) {
      return [
        if (problem != null && !view.isTurning) GameHint(problem, center: true),
        AppButton(
          label: view.isTurning ? '모두에게 보여 주고 있어요' : (room.spin == null ? game.run : game.again),
          onPressed: _busy || view.isTurning || problem != null ? null : () => _act(_notifier.spin),
        ),
      ];
    }
    if (room.isJoined) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
          child: Semantics(
            liveRegion: true,
            child: GameHint(
              view.isTurning ? '결과가 나오고 있어요' : '방장이 ${game == GameType.ladder ? '타면' : '돌리면'} 여기에 함께 보여요',
              center: true,
            ),
          ),
        ),
      ];
    }
    return [
      isLoggedIn
          ? AppButton(label: '함께하기', onPressed: _join)
          : AppButton(label: '로그인하고 함께하기', onPressed: () => context.push(loginLocation())),
    ];
  }
}

/// 닫혔거나 사라진 방. 까닭은 방장에게만 온다.
class _Closed extends StatelessWidget {
  const _Closed({required this.reason, required this.onBack});

  final String? reason;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '미니게임',
    onBack: context.canPop() ? null : onBack,
    body: MessageView(
      scene: SolidScene.gone,
      title: '닫힌 방이에요',
      message: reason == null ? '이 방은 더 이용할 수 없어요. 새 방을 만들어 보세요.' : '까닭: $reason',
      actionLabel: '다른 게임 하러 가기',
      onAction: () => openInvited(context, gamesPath),
    ),
  );
}

/// 판 위에 붙는 한 줄 안내.
class _Strip extends StatelessWidget {
  const _Strip({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s14),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s10),
      decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Row(
        spacing: AppSpace.s8,
        children: [
          LineIcon(icon, size: 20),
          Expanded(
            child: Text(
              keepWords(text),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s8),
    child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
  );
}

/// 방에 있는 사람 하나. 나는 크림슨이다.
class _PlayerTag extends StatelessWidget {
  const _PlayerTag(this.player);

  final Player player;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: [player.name, if (player.isHost) '방장', if (player.isMe) '나'].join(', '),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: 7),
        decoration: ShapeDecoration(
          color: player.isMe ? colors.bgBrandWeak : colors.bgNeutralWeak,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s6,
          children: [
            Text(
              player.name,
              style: textTheme.bodyLarge?.copyWith(
                fontSize: AppFont.s15,
                color: player.isMe ? colors.fgBrand : colors.fgNeutral,
              ),
            ),
            if (player.isHost) Text('방장', style: textTheme.labelSmall?.copyWith(color: colors.fgMuted)),
          ],
        ),
      ),
    );
  }
}

class _PastRow extends StatelessWidget {
  const _PastRow(this.past);

  final PastResult past;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final number = Text('${past.number}번째', style: textTheme.bodyMedium);
    final game = Text(past.game.short, style: textTheme.bodyMedium);
    final result = Text(
      keepWords(resultLine(past.game, past.title, past.detail)),
      style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
        // 큰 글자에서는 결과가 들어갈 폭이 남지 않아 아래로 내린다
        child: MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: AppSpace.s12, children: [number, game]),
                  result,
                ],
              )
            : Row(
                spacing: AppSpace.s12,
                children: [
                  number,
                  Expanded(child: result),
                  game,
                ],
              ),
      ),
    );
  }
}

class _RoomSkeleton extends StatelessWidget {
  const _RoomSkeleton();

  @override
  Widget build(BuildContext context) => const SkeletonPage(
    children: [
      Skeleton(height: 300, radius: AppRadius.r6),
      SizedBox(height: AppSpace.s24),
      SkeletonLine(.5, height: 26),
      SizedBox(height: AppSpace.s24),
      SkeletonLine(.8),
    ],
  );
}
