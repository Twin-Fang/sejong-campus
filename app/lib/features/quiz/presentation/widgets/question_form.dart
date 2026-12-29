import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/pick_photos.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../game/presentation/game_labels.dart' show plusPath, removePath;
import '../../../game/presentation/widgets/game_parts.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../quiz_labels.dart';
import 'quiz_parts.dart';
import 'quiz_photo.dart';

const _gap = SizedBox(height: AppSpace.s20);

/// 문제 하나를 고치는 칸들.
class QuestionForm extends StatelessWidget {
  const QuestionForm({super.key, required this.question, required this.number, required this.onChanged});

  final QuizQuestion question;
  final int number;
  final ValueChanged<QuizQuestion> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppLineTabs(
        options: [for (final kind in QuizKind.values) (kind, kind.label)],
        selected: question.kind,
        onSelect: (kind) => onChanged(question.turnInto(kind)),
      ),
      _gap,
      QuizField(
        label: '$number번 문제',
        hint: question.kind == QuizKind.ox ? '맞는지 틀린지 고를 수 있는 문장을 적어 주세요' : '무엇을 물어볼까요?',
        text: question.text,
        maxLength: quizTextLength,
        minLines: 2,
        onChanged: (text) => onChanged(question.change(text: text)),
      ),
      _gap,
      const QuizLabel('사진', note: '넣지 않아도 돼요'),
      _PhotoField(
        imageId: question.imageId,
        onChanged: (id) => onChanged(question.change(imageId: () => id)),
      ),
      _gap,
      ...switch (question.kind) {
        QuizKind.ox => _ox(context),
        QuizKind.choice => _choices(context),
        QuizKind.short => [
          const QuizLabel('정답으로 인정할 답'),
          _AnswerTags(
            answers: question.answers,
            onChanged: (answers) => onChanged(question.change(answers: answers)),
          ),
        ],
      },
      _gap,
      const QuizLabel('푸는 시간'),
      Wrap(
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: [
          for (final seconds in quizSeconds)
            AppChip(
              label: '$seconds초',
              selected: seconds == question.seconds,
              onTap: () => onChanged(question.change(seconds: seconds)),
            ),
        ],
      ),
      _gap,
      const QuizLabel('해설', note: '넣지 않아도 돼요. 정답을 보일 때 함께 보여요'),
      QuizField(
        semanticsLabel: '해설',
        hint: '왜 그 답인지 적어 보세요',
        text: question.explanation,
        maxLength: quizExplanationLength,
        minLines: 2,
        onChanged: (text) => onChanged(question.change(explanation: text)),
      ),
    ],
  );

  void _pickRight(String value) {
    AppHaptics.select();
    onChanged(question.change(answers: [value]));
  }

  List<Widget> _ox(BuildContext context) {
    final colors = context.colors;
    return [
      const QuizLabel('정답'),
      Row(
        spacing: AppSpace.s10,
        children: [
          for (final value in const ['O', 'X'])
            Expanded(
              child: Semantics(
                inMutuallyExclusiveGroup: true,
                checked: question.answers.contains(value),
                label: value,
                child: Material(
                  color: question.answers.contains(value) ? colors.bgPositiveWeak : colors.bgNeutralWeak,
                  borderRadius: BorderRadius.circular(AppRadius.r4),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _pickRight(value),
                    child: SizedBox(
                      height: 120,
                      child: Center(
                        child: OxMark(
                          value,
                          size: 60,
                          color: question.answers.contains(value) ? colors.fgPositive : colors.fgSubtle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _choices(BuildContext context) => [
    const QuizLabel('보기', note: '번호를 누르면 정답이 돼요'),
    for (final (index, choice) in question.choices.indexed)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        child: Row(
          spacing: AppSpace.s4,
          children: [
            _RightMark(
              number: index + 1,
              isRight: question.answers.contains('${index + 1}'),
              onTap: () => _pickRight('${index + 1}'),
            ),
            Expanded(
              child: QuizField(
                semanticsLabel: '${index + 1}번 보기',
                hint: '${index + 1}번 보기',
                text: choice,
                maxLength: quizChoiceLength,
                onChanged: (text) => onChanged(question.change(choices: [...question.choices]..[index] = text)),
              ),
            ),
            if (question.choices.length > quizMinChoices)
              IconButton(
                tooltip: '${index + 1}번 보기 지우기',
                onPressed: () => onChanged(question.removeChoice(index)),
                icon: LineIcon(removePath, size: 20, color: context.colors.fgMuted),
              ),
          ],
        ),
      ),
    if (question.choices.length < quizMaxChoices)
      QuizAddButton(
        label: '보기 더하기',
        onPressed: () => onChanged(question.change(choices: [...question.choices, ''])),
      ),
  ];
}

/// 하나를 더하는 크림슨 글 버튼.
class QuizAddButton extends StatelessWidget {
  const QuizAddButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(foregroundColor: context.colors.fgBrand, minimumSize: const Size(0, 56)),
      icon: LineIcon(plusPath, size: 20, color: context.colors.fgBrand),
      label: Text(
        label,
        style: const TextStyle(fontSize: AppFont.s16, fontWeight: AppFont.bold),
      ),
    ),
  );
}

class _RightMark extends StatelessWidget {
  const _RightMark({required this.number, required this.isRight, required this.onTap});

  final int number;
  final bool isRight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isRight,
      label: '$number번을 정답으로 고르기',
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isRight ? colors.fgPositive : null,
                border: isRight ? null : Border.all(color: colors.fgPlaceholder, width: 1.5),
              ),
              child: isRight
                  ? const LineIcon(checkPath, size: 18, color: AppColors.onSolid)
                  : MediaQuery.withNoTextScaling(
                      child: Text(
                        '$number',
                        style: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.extraBold),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 값을 밖에서 갖는 입력 칸. 밖에서 바뀌면(되돌리기, 보기 지우기) 칸의 글도 맞춘다.
class QuizField extends StatefulWidget {
  const QuizField({
    super.key,
    this.label,
    this.semanticsLabel,
    required this.hint,
    required this.text,
    required this.maxLength,
    required this.onChanged,
    this.minLines = 1,
  });

  final String? label;

  /// 이름표를 따로 그렸을 때 화면 낭독기가 읽을 이름.
  final String? semanticsLabel;
  final String hint;
  final String text;
  final int maxLength;
  final int minLines;
  final ValueChanged<String> onChanged;

  @override
  State<QuizField> createState() => _QuizFieldState();
}

class _QuizFieldState extends State<QuizField> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void didUpdateWidget(QuizField old) {
    super.didUpdateWidget(old);
    if (widget.text != _controller.text) _controller.text = widget.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.semanticsLabel,
    child: AppTextField(
      label: widget.label,
      hint: widget.hint,
      controller: _controller,
      maxLength: widget.maxLength,
      minLines: widget.minLines,
      maxLines: null,
      onChanged: widget.onChanged,
    ),
  );
}

/// 문제의 사진 한 장. 고르는 대로 올린다.
class _PhotoField extends ConsumerStatefulWidget {
  const _PhotoField({required this.imageId, required this.onChanged});

  final String? imageId;
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<_PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends ConsumerState<_PhotoField> {
  bool _isUploading = false;

  Future<void> _pick() async {
    final repository = ref.read(quizRepositoryProvider);
    setState(() => _isUploading = true);
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      String? id;
      await attempt(context, () async => id = await repository.uploadPhoto(file.name, await file.readAsBytes()));
      if (id != null && mounted) widget.onChanged(id);
    } on PlatformException {
      if (mounted) showErrorNotice(context, '사진을 가져오지 못했어요. 다시 골라 주세요.');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageId = widget.imageId, pick = _isUploading ? null : _pick;
    return Wrap(
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (imageId != null)
          SizedBox(width: 132, child: QuizPhoto('/api/files/$imageId/content', key: ValueKey(imageId), height: 92)),
        AppButton(
          label: _isUploading ? '올리고 있어요' : (imageId == null ? '사진 넣기' : '사진 바꾸기'),
          neutral: true,
          compact: true,
          onPressed: pick,
        ),
        if (imageId != null)
          AppButton(
            label: '사진 빼기',
            neutral: true,
            compact: true,
            onPressed: _isUploading ? null : () => widget.onChanged(null),
          ),
      ],
    );
  }
}

/// 단답형에서 인정할 답.
class _AnswerTags extends StatefulWidget {
  const _AnswerTags({required this.answers, required this.onChanged});

  final List<String> answers;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_AnswerTags> createState() => _AnswerTagsState();
}

class _AnswerTagsState extends State<_AnswerTags> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final next = _text.text.trim();
    // 이어서 적게 자판을 남긴다
    _focus.requestFocus();
    if (plainAnswer(next).isEmpty) return;
    _text.clear();
    if (widget.answers.any((it) => plainAnswer(it) == plainAnswer(next))) {
      return showNotice(context, '이미 더한 답이에요', kind: NoticeKind.info);
    }
    widget.onChanged([...widget.answers, next]);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, answers = widget.answers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (answers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s10),
            child: Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                for (final (index, answer) in answers.indexed)
                  Container(
                    padding: const EdgeInsets.only(left: AppSpace.s14),
                    decoration: BoxDecoration(
                      color: colors.bgPositiveWeak,
                      borderRadius: BorderRadius.circular(AppRadius.r3),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            keepWords(answer),
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                          ),
                        ),
                        IconButton(
                          tooltip: '$answer 빼기',
                          onPressed: () => widget.onChanged([...answers]..removeAt(index)),
                          icon: LineIcon(removePath, size: 16, color: colors.fgMuted),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (answers.length < quizMaxAnswers) ...[
          Row(
            spacing: AppSpace.s8,
            children: [
              Expanded(
                child: Semantics(
                  label: '인정할 답',
                  child: AppTextField(
                    hint: answers.isEmpty ? '예: 큐' : '다른 표현도 적어 보세요',
                    controller: _text,
                    focusNode: _focus,
                    maxLength: quizAnswerLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _add(),
                  ),
                ),
              ),
              AppButton(label: '더하기', neutral: true, compact: true, onPressed: _add),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
        ],
        const GameHint('띄어쓰기와 대소문자는 달라도 맞아요. 한글과 영어처럼 다르게 쓰는 답은 따로 더해 주세요.'),
      ],
    );
  }
}
