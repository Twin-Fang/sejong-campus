import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../game/presentation/providers/game_nickname.dart';
import '../../../game/presentation/widgets/game_parts.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../quiz_labels.dart';
import '../widgets/quiz_parts.dart';

const _rules = [
  (isNicknameAllowed: false, title: '실명만', about: '학교에 등록된 이름으로 보여요. 강의에서 쓰기 좋아요.'),
  (isNicknameAllowed: true, title: '별명도 가능', about: '들어올 때 실명이나 별명을 골라요.'),
];

/// 방 열기 설정.
class QuizOpenPage extends ConsumerWidget {
  const QuizOpenPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BackScaffold(
    title: '방 열기',
    body: QuizLoaded(
      value: ref.watch(quizProvider(id)),
      missing: '퀴즈를 찾지 못했어요',
      failed: '퀴즈를 불러오지 못했어요',
      onRetry: () => ref.invalidate(quizProvider(id)),
      builder: _Settings.new,
    ),
  );
}

class _Settings extends ConsumerStatefulWidget {
  const _Settings(this.quiz);

  final Quiz quiz;

  @override
  ConsumerState<_Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<_Settings> {
  late final _name = TextEditingController(
    text: widget.quiz.draft.title.characters.take(quizRoomNameLength).toString(),
  );
  final _nickname = TextEditingController();
  bool _isNicknameAllowed = false, _hostPlays = false, _busy = false;

  bool get _isNamed => _hostPlays && _isNicknameAllowed;

  @override
  void initState() {
    super.initState();
    _fillNickname();
  }

  Future<void> _fillNickname() async {
    try {
      final me = await ref.read(meProvider.future);
      if (me == null) return;
      final nickname = await firstNickname(me, maxLength: quizNicknameLength);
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

  Future<void> _open() async {
    setState(() => _busy = true);
    final nickname = _isNamed ? _nickname.text.trim() : null;
    String? id;
    await attempt(
      context,
      () async => id = await ref.read(quizRepositoryProvider).open(widget.quiz.id, (
        name: _name.text.trim(),
        isNicknameAllowed: _isNicknameAllowed,
        hostPlays: _hostPlays,
        nickname: nickname,
      )),
    );
    if (!mounted) return;
    final opened = id;
    if (opened == null) return setState(() => _busy = false);
    if (nickname != null) {
      if (ref.read(meProvider).value case final me?) await keepNickname(me, nickname);
      if (!mounted) return;
    }
    context.pushReplacement(quizRoomPath(opened));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_name, _nickname]),
    builder: (context, _) {
      final textTheme = Theme.of(context).textTheme;
      final QuizDraft(:title, :questions) = widget.quiz.draft;
      final isReady = _name.text.trim().isNotEmpty && (!_isNamed || _nickname.text.trim().isNotEmpty);
      return GameLayout(
        footer: [AppButton(label: '방 열기', onPressed: isReady && !_busy ? _open : null)],
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(keepWords('$title · ${questions.length}문제'), style: textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s20),
                AppTextField(
                  label: '방 이름',
                  controller: _name,
                  maxLength: quizRoomNameLength,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpace.s20),
                const QuizLabel('어떤 이름으로 함께할까요?'),
                for (final rule in _rules) ...[_ruleRow(context, rule), const Divider()],
                const SizedBox(height: AppSpace.s12),
                AppSwitchRow(
                  label: '나도 풀기',
                  description: _hostPlays ? '문제를 함께 풀고 순위에도 나와요' : '진행만 해요. 큰 화면에 띄우기 좋아요',
                  value: _hostPlays,
                  onChanged: (hostPlays) => setState(() => _hostPlays = hostPlays),
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                ),
                const Divider(),
                const SizedBox(height: AppSpace.s16),
                if (_isNamed) ...[
                  AppTextField(
                    label: '방에서 쓸 이름',
                    controller: _nickname,
                    maxLength: quizNicknameLength,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpace.s16),
                ],
                if (_hostPlays) ...[
                  const GameHint('내 답이 화면에 보여요. 큰 화면에 띄울 때는 진행만 하는 게 좋아요.'),
                  const SizedBox(height: AppSpace.s16),
                ],
                const GameHint('사람이 들어온 뒤에는 이 설정을 그대로 써요.'),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _ruleRow(BuildContext context, ({bool isNicknameAllowed, String title, String about}) rule) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final isPicked = rule.isNicknameAllowed == _isNicknameAllowed;
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isPicked,
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            setState(() => _isNicknameAllowed = rule.isNicknameAllowed);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
            child: Row(
              spacing: AppSpace.s14,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isPicked ? colors.fgBrand : colors.fgPlaceholder,
                      width: isPicked ? 8 : 1.5,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rule.title, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                      Text(keepWords(rule.about), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
