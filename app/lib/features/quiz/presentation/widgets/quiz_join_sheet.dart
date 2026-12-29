import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../game/presentation/providers/game_nickname.dart';
import '../../../game/presentation/widgets/game_sheet.dart';
import '../../domain/entities/quiz.dart';
import '../providers/quiz_room_provider.dart';

/// 방에서 쓸 이름을 정하고 들어간다. 닫으면 구경한다.
class QuizJoinSheet extends ConsumerStatefulWidget {
  const QuizJoinSheet({super.key, required this.room, required this.me, required this.nickname});

  final QuizRoom room;
  final Me me;

  /// 처음에 적어 둘 이름.
  final String nickname;

  @override
  ConsumerState<QuizJoinSheet> createState() => _QuizJoinSheetState();
}

class _QuizJoinSheetState extends ConsumerState<QuizJoinSheet> {
  late final _nickname = TextEditingController(text: widget.nickname);
  bool _busy = false;

  bool get _isNamed => widget.room.isNicknameAllowed;
  bool get _isReady => !_busy && (!_isNamed || _nickname.text.trim().isNotEmpty);

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (!_isReady) return;
    final id = widget.room.id, nickname = _isNamed ? _nickname.text.trim() : null;
    setState(() => _busy = true);
    final joined = await attempt(
      context,
      () => ref.read(quizRoomProvider(id).notifier).act((repository) => repository.join(id, nickname)),
    );
    if (joined && nickname != null) await keepNickname(widget.me, nickname);
    if (!mounted) return;
    joined ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _nickname,
    builder: (_, _) => GameSheet(
      title: _isNamed ? '방에서 어떤 이름을 쓸까요?' : '실명으로 함께해요',
      message: _isNamed
          ? '별명을 써도 돼요. 학번과 프로필은 보이지 않아요.'
          : '이 방은 모두 실명을 써요. 방에 있는 사람에게 학교에 등록된 이름(${widget.me.name})이 보여요. 같은 이름이 있으면 학과도 함께 보여요.',
      footer: [AppButton(label: '함께하기', onPressed: _isReady ? _join : null)],
      children: [
        if (_isNamed)
          AppTextField(
            label: '방에서 쓸 이름',
            controller: _nickname,
            maxLength: quizNicknameLength,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _join(),
          ),
      ],
    ),
  );
}
