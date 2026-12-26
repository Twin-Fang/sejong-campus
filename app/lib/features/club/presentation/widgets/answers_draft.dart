import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/club.dart';
import 'club_fields.dart';
import 'club_parts.dart';
import 'photo_pick.dart';

/// 질문에 적거나 고른 답. 지원서와 참석 신청서가 함께 쓴다.
class AnswersDraft {
  AnswersDraft(this.questions, Map<String, List<String>> before)
    : _written = {
        for (final question in questions)
          if (_isWritten(question)) question.id: TextEditingController(text: before[question.id]?.firstOrNull),
      },
      _chosen = {
        for (final question in questions)
          if (!_isWritten(question)) question.id: before[question.id] ?? const [],
      };

  static bool _isWritten(RecruitQuestion question) =>
      question.kind == RecruitQuestionKind.shortText || question.kind == RecruitQuestionKind.longText;

  final List<RecruitQuestion> questions;
  final Map<String, TextEditingController> _written;

  /// 고른 보기나 올린 사진.
  final Map<String, List<String>> _chosen;

  /// 질문의 id마다 보낼 답. 적지 않았으면 비어 있다.
  Map<String, List<String>> get values => {
    for (final question in questions)
      question.id:
          _chosen[question.id] ?? [if (_written[question.id]!.text.trim() case final text when text.isNotEmpty) text],
  };

  /// 꼭 답해야 하는데 아직 답하지 않은 질문 수.
  int get missing {
    final values = this.values;
    return questions.where((it) => it.required && values[it.id]!.isEmpty).length;
  }

  /// 그 사이에 질문이 바뀌었으면 남아 있는 질문의 답만 되살린다.
  void restore(Map<String, Object?> kept) {
    for (final MapEntry(:key, :value) in _written.entries) {
      value.text = (kept[key] as List<String>?)?.firstOrNull ?? value.text;
    }
    _chosen.updateAll((key, value) => kept[key] as List<String>? ?? value);
  }

  void dispose() {
    for (final field in _written.values) {
      field.dispose();
    }
  }
}

/// 질문 하나에 답하는 칸.
class AnswerField extends StatelessWidget {
  const AnswerField({super.key, required this.question, required this.answers, required this.onChanged});

  final RecruitQuestion question;
  final AnswersDraft answers;
  final VoidCallback onChanged;

  void _choose(List<String> next) {
    answers._chosen[question.id] = next;
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final label = question.required ? question.content : '${question.content} (답하지 않아도 돼요)';
    final field = answers._written[question.id];
    if (field != null) {
      return question.kind == RecruitQuestionKind.shortText
          ? AppTextField(label: keepWords(label), controller: field, maxLength: 100, onChanged: (_) => onChanged())
          : ClubTextArea(label: keepWords(label), controller: field, maxLength: 1000, onChanged: (_) => onChanged());
    }
    final chosen = answers._chosen[question.id]!, many = question.kind == RecruitQuestionKind.multipleChoice;
    final isPhoto = question.kind == RecruitQuestionKind.photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          keepWords(
            [label, if (many) '여러 개 고를 수 있어요' else if (!question.required && !isPhoto) '하나만 고를 수 있어요'].join(' · '),
          ),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold),
        ),
        if (isPhoto) ...[
          const SizedBox(height: AppSpace.s8),
          PhotoPick(label: '사진', isReceipt: false, fileId: chosen.firstOrNull, onChanged: (id) => _choose([?id])),
        ],
        for (final option in question.options)
          ClubChoice(
            label: option,
            many: many,
            selected: chosen.contains(option),
            onTap: () => _toggle(option, chosen, many: many),
          ),
      ],
    );
  }

  void _toggle(String option, List<String> chosen, {required bool many}) {
    if (chosen.contains(option)) {
      // 꼭 답하지 않아도 되면 고른 것을 다시 눌러 풀 수 있다
      if (many || !question.required) _choose([...chosen.where((it) => it != option)]);
    } else {
      _choose(many ? [...chosen, option] : [option]);
    }
  }
}
