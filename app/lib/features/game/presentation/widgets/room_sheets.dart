import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart' show webUrl;
import '../../../../core/links/share_text.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/bright_screen.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../chat/chat_providers.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/chat_labels.dart' show roomName;
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import '../providers/game_nickname.dart';
import '../providers/game_room_provider.dart';
import 'game_parts.dart';
import 'game_sheet.dart';
import 'list_editors.dart';
import 'lunch_editor.dart';

/// 방이나 결과를 남길 채팅방을 고른다. 고르지 않으면 null이다. 퀴즈 방도 쓴다.
Future<String?> pickChatRoom(BuildContext context, WidgetRef ref, {required String title}) async {
  List<ChatRoom>? found;
  await attempt(context, () async => found = await ref.read(chatRepositoryProvider).getRooms(null));
  if (!context.mounted || found == null) return null;
  final rooms = [...found!.where((it) => !it.closed)];
  if (rooms.isEmpty) {
    showNotice(context, '친구나 팀과 채팅을 시작하면 여기에서 고를 수 있어요.', kind: NoticeKind.info);
    return null;
  }
  return showChoiceSheet<String>(
    context,
    title: title,
    choices: [for (final room in rooms) (value: room.id, label: roomName(room), detail: '${room.memberCount}명')],
  );
}

/// 친구 부르기: QR, 코드, 링크. 채팅방에 보내기를 누르면 true를 돌려준다.
class InviteSheet extends StatelessWidget {
  const InviteSheet({super.key, required this.room});

  final GameRoom room;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: webUrl(roomPath(room.id))));
    if (context.mounted) showNotice(context, '링크를 복사했어요');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GameSheet(
      title: '친구 부르기',
      message: '링크를 받은 사람은 로그인하지 않아도 구경할 수 있어요.',
      footer: [
        AppButton(label: '링크 복사하기', onPressed: () => _copy(context)),
        AppButton(label: '채팅방에 보내기', neutral: true, onPressed: () => Navigator.pop(context, true)),
        AppButton(label: keepWords('다른 앱으로 공유하기'), neutral: true, onPressed: () => shareText(inviteText(room))),
      ],
      children: [
        Center(
          child: BrightScreen(child: QrCode(webUrl(roomPath(room.id)), label: '방으로 들어오는 QR')),
        ),
        const SizedBox(height: AppSpace.s12),
        MergeSemantics(
          child: Column(
            children: [
              Text('방 코드', style: textTheme.bodyMedium),
              Text(
                room.code ?? '',
                // 한 글자씩 읽어야 옮겨 적을 수 있다
                semanticsLabel: room.code?.split('').join(' '),
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: 34,
                  fontWeight: AppFont.extraBold,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 방에서 쓸 이름을 적고 들어온다. 닫으면 구경한다.
class JoinSheet extends ConsumerStatefulWidget {
  const JoinSheet({super.key, required this.roomId, required this.me, required this.nickname});

  final String roomId;
  final Me me;

  /// 처음에 적어 둘 이름.
  final String nickname;

  @override
  ConsumerState<JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends ConsumerState<JoinSheet> {
  late final _nickname = TextEditingController(text: widget.nickname);
  bool _busy = false;

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final nickname = _nickname.text.trim();
    if (_busy || nickname.isEmpty || isMoney(nickname)) return;
    setState(() => _busy = true);
    final joined = await attempt(context, () => ref.read(gameRoomProvider(widget.roomId).notifier).join(nickname));
    if (joined) await keepNickname(widget.me, nickname);
    if (!mounted) return;
    joined ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _nickname,
    builder: (_, _) {
      final hasMoney = isMoney(_nickname.text);
      return GameSheet(
        title: '방에서 어떤 이름을 쓸까요?',
        message: '구경하는 사람에게도 이 이름이 보여요. 학번과 프로필은 보이지 않아요.',
        footer: [
          AppButton(label: '함께하기', onPressed: _busy || hasMoney || _nickname.text.trim().isEmpty ? null : _join),
        ],
        children: [
          AppTextField(
            label: '방에서 쓸 이름',
            controller: _nickname,
            maxLength: nameLength,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _join(),
          ),
          if (hasMoney) ...[const SizedBox(height: AppSpace.s12), const GameHint(moneyFound, isBad: true)],
        ],
      );
    },
  );
}

/// 방장이 지금 게임에서 고를 것을 바꾼다. 저장하면 모두의 화면이 바뀐다.
class SetupSheet extends ConsumerStatefulWidget {
  const SetupSheet({super.key, required this.room});

  final GameRoom room;

  @override
  ConsumerState<SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<SetupSheet> {
  late final _before = widget.room.setup!;
  late LunchSetup _lunch = _before.lunch;
  late List<String> _outcomes = outcomesFor(
    widget.room.players.length < minChoices ? minChoices : widget.room.players.length,
    _before.outcomes,
  );
  late List<WheelItem> _items = _before.items.isEmpty
      ? const [(name: '', weight: 1), (name: '', weight: 1)]
      : _before.items;
  bool _busy = false;

  GameType get _game => widget.room.game;

  Future<void> _save() async {
    setState(() => _busy = true);
    final setup = switch (_game) {
      GameType.lunch => (lunch: _lunch, outcomes: _before.outcomes, people: _before.people, items: _before.items),
      GameType.ladder => (
        lunch: _before.lunch,
        outcomes: [for (final outcome in _outcomes) outcome.trim()],
        people: _before.people,
        items: _before.items,
      ),
      GameType.wheel => (
        lunch: _before.lunch,
        outcomes: _before.outcomes,
        people: false,
        items: [for (final item in _items) (name: item.name.trim(), weight: item.weight)],
      ),
    };
    final saved = await attempt(
      context,
      () => ref.read(gameRoomProvider(widget.room.id).notifier).changeSetup(_game, setup),
    );
    if (!mounted) return;
    if (!saved) return setState(() => _busy = false);
    showNotice(context, '고쳤어요');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isReady = switch (_game) {
      GameType.lunch =>
        candidatesOf(ref.watch(gameFoodsProvider(_lunch.cafeteria)).value ?? const [], _lunch).length >= minChoices,
      GameType.ladder => isUsable(_outcomes),
      GameType.wheel => isUsable([for (final item in _items) item.name]),
    };
    return GameSheet(
      title: switch (_game) {
        GameType.lunch => '메뉴 고르기',
        GameType.ladder => '어떤 결과를 넣을까요?',
        GameType.wheel => '무엇을 돌릴까요?',
      },
      footer: [
        AppButton(
          label: _game != GameType.lunch ? '다 고쳤어요' : (isReady ? '다 골랐어요' : '두 가지는 남겨 주세요'),
          onPressed: isReady && !_busy ? _save : null,
        ),
      ],
      children: [
        switch (_game) {
          GameType.lunch => LunchEditor(
            lunch: _lunch,
            isInset: false,
            onChanged: (lunch) => setState(() => _lunch = lunch),
          ),
          GameType.ladder => LadderEditor(
            outcomes: _outcomes,
            onChanged: (_, outcomes) => setState(() => _outcomes = outcomes),
          ),
          GameType.wheel => WheelEditor(items: _items, onChanged: (items) => setState(() => _items = items)),
        },
      ],
    );
  }
}
