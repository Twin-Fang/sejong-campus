import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../market/presentation/widgets/form_fields.dart' show ChipField;
import '../../domain/entities/club.dart';
import 'club_fields.dart';

const _max = 10;

/// 만드는 중인 질문. 보기는 고르는 질문이 아니어도 남겨 두었다가 보낼 때 뺀다.
class QuestionDraft {
  QuestionDraft({
    String content = '',
    this.kind = RecruitQuestionKind.shortText,
    List<String> options = const [],
    this.required = true,
  }) : content = TextEditingController(text: content),
       options = OptionTexts(options);

  QuestionDraft.of(RecruitQuestion question)
    : this(content: question.content, kind: question.kind, options: question.options, required: question.required);

  QuestionDraft.fromJson(Map<String, Object?> json)
    : this(
        content: json['content']! as String,
        kind: RecruitQuestionKind.values.byName(json['kind']! as String),
        options: json['options']! as List<String>,
        required: json['required']! as bool,
      );

  final TextEditingController content;
  final OptionTexts options;
  RecruitQuestionKind kind;
  bool required;

  bool get isReady => content.text.trim().isNotEmpty && (!kind.isChoice || options.isReady);

  RecruitQuestion toQuestion() => (
    id: '',
    content: content.text.trim(),
    kind: kind,
    options: kind.isChoice ? options.texts : const [],
    required: required,
  );

  Map<String, Object?> toJson() => {
    'content': content.text,
    'kind': kind.name,
    'options': options.texts,
    'required': required,
  };

  void dispose() {
    content.dispose();
    options.dispose();
  }
}

/// 지원서와 참석 신청서의 질문을 만든다. 10개까지.
class QuestionsField extends StatelessWidget {
  const QuestionsField({
    super.key,
    required this.questions,
    required this.isLocked,
    required this.onChanged,
    this.isEvent = false,
  });

  final List<QuestionDraft> questions;

  /// 바꿀 수 없으면 넣고 지우는 버튼을 숨긴다.
  final bool isLocked;
  final VoidCallback onChanged;

  /// 행사의 참석 신청서면 사진도 받는다.
  final bool isEvent;

  void _change(VoidCallback change) {
    change();
    onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s24,
    children: [
      for (final (index, question) in questions.indexed)
        Column(
          key: ObjectKey(question),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s14,
          children: [
            const Divider(),
            Semantics(
              header: true,
              child: Text(
                '질문 ${index + 1}',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
              ),
            ),
            AppTextField(
              label: '무엇을 물어볼까요?',
              hint: isEvent ? '어떻게 갈까요?' : '우리 동아리에 지원한 이유가 뭐예요?',
              controller: question.content,
              maxLength: 100,
              onChanged: (_) => onChanged(),
            ),
            ChipField(
              label: '답하는 방법',
              options: [
                for (final kind in RecruitQuestionKind.values)
                  if (isEvent || kind != RecruitQuestionKind.photo) (kind, kind.label),
              ],
              selected: question.kind,
              onSelect: (kind) => _change(() => question.kind = kind),
            ),
            if (question.kind.isChoice) OptionsField(options: question.options, onChanged: onChanged),
            AppSwitchRow(
              label: '꼭 답해야 해요',
              padding: EdgeInsets.zero,
              value: question.required,
              onChanged: (required) => _change(() => question.required = required),
            ),
            if (!isLocked)
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: '질문 ${index + 1} 지우기',
                  excludeSemantics: true,
                  onTap: () => _remove(question),
                  child: AppButton(label: '질문 지우기', neutral: true, compact: true, onPressed: () => _remove(question)),
                ),
              ),
          ],
        ),
      if (questions.length < _max && !isLocked)
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: '질문 넣기',
            neutral: true,
            compact: true,
            onPressed: () => _change(() => questions.add(QuestionDraft())),
          ),
        ),
    ],
  );

  void _remove(QuestionDraft question) {
    _change(() => questions.remove(question));
    // 칸이 화면에서 빠진 뒤에 버린다
    WidgetsBinding.instance.addPostFrameCallback((_) => question.dispose());
  }
}
