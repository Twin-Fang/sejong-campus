import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import '../providers/game_nickname.dart';
import '../widgets/game_parts.dart';

/// 같이 하는 방 만들기. [chatRoomId]가 있으면 그 채팅방에서 열어 만들자마자 보낸다.
class GameCreatePage extends ConsumerStatefulWidget {
  const GameCreatePage({super.key, required this.game, required this.chatRoomId});

  final GameType game;
  final String? chatRoomId;

  @override
  ConsumerState<GameCreatePage> createState() => _GameCreatePageState();
}

class _GameCreatePageState extends ConsumerState<GameCreatePage> {
  final _name = TextEditingController(text: '점심 뭐 먹지');
  final _nickname = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _fillNickname();
  }

  Future<void> _fillNickname() async {
    try {
      final me = await ref.read(meProvider.future);
      if (me == null) return;
      final nickname = await firstNickname(me);
      if (mounted && _nickname.text.isEmpty) _nickname.text = nickname;
    } on AppException {
      return; // 비워 두면 직접 적는다
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _nickname.dispose();
    super.dispose();
  }

  /// 혼자 하던 것을 이어서 한다. 룰렛에서 왔을 때만 적은 항목으로 돌리고, 나머지는 방에 있는 사람으로 돌린다.
  GameSetup get _setup {
    final solo = ref.read(soloSetupProvider);
    final items = isUsable([for (final item in solo.items) item.name])
        ? [for (final item in solo.items) (name: item.name.trim(), weight: item.weight)]
        : const <WheelItem>[];
    return (
      lunch: solo.lunch,
      outcomes: [
        for (final outcome in solo.outcomes) outcome.trim().isEmpty || isMoney(outcome) ? pass : outcome.trim(),
      ],
      people: widget.game != GameType.wheel || items.isEmpty,
      items: items,
    );
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    final repository = ref.read(gameRepositoryProvider), nickname = _nickname.text.trim();
    String? id;
    await attempt(
      context,
      () async =>
          id = await repository.create(name: _name.text.trim(), nickname: nickname, game: widget.game, setup: _setup),
    );
    if (!mounted) return;
    final made = id;
    if (made == null) return setState(() => _busy = false);
    if (ref.read(meProvider).value case final me?) await keepNickname(me, nickname);
    if (!mounted) return;
    // 방은 만들었으니 보내지 못해도 방으로 간다
    if (widget.chatRoomId case final chat?) {
      final sent = await attempt(context, () => repository.share(made, chatRoomId: chat, messageId: newId()));
      if (!mounted) return;
      if (sent) showNotice(context, '채팅방에 미니게임을 열었어요');
    } else {
      showNotice(context, '방을 만들었어요');
    }
    context.pushReplacement(roomPath(made));
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '같이 하기',
    body: ListenableBuilder(
      listenable: Listenable.merge([_name, _nickname]),
      builder: (context, _) {
        final texts = [_name.text, _nickname.text];
        final isReady = texts.every((it) => it.trim().isNotEmpty && !isMoney(it));
        return GameLayout(
          footer: [AppButton(label: '방 만들기', onPressed: isReady && !_busy ? _create : null)],
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(header: true, child: Text('방을 만들까요?', style: Theme.of(context).textTheme.headlineMedium)),
                  const SizedBox(height: AppSpace.s8),
                  const GameHint('모두의 화면에 같은 결과가 동시에 보여요. 결과는 서버가 정해서 방을 만든 사람도 미리 볼 수 없어요.'),
                  const SizedBox(height: AppSpace.s24),
                  AppTextField(
                    label: '방 이름',
                    controller: _name,
                    maxLength: roomNameLength,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpace.s20),
                  AppTextField(
                    label: '방에서 쓸 이름',
                    controller: _nickname,
                    maxLength: nameLength,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpace.s20),
                  const GameHint('로그인하지 않은 사람도 링크로 구경할 수 있어요. 구경하는 사람에게는 방에서 쓰는 이름만 보여요.'),
                  const SizedBox(height: AppSpace.s12),
                  GameHint.money(texts),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
