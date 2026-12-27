import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/evaluation.dart';
import '../providers/evaluation_data_providers.dart';

/// 과목 하나의 문항과 의견. 여기서는 확인만 하고 학교에 보내지 않는다.
class EvaluationCourseForm extends ConsumerWidget {
  const EvaluationCourseForm({
    super.key,
    required this.course,
    required this.first,
    required this.onBack,
    required this.onConfirm,
  });

  final EvaluationCourse course;

  /// 이미 확인한 답.
  final EvaluationInput? first;
  final VoidCallback onBack;
  final ValueChanged<EvaluationInput> onConfirm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = evaluationSheetProvider((course: course, needsDraft: first == null));
    final async = ref.watch(provider);
    void reload() => ref.invalidate(provider);
    final Widget body;
    if (async.isLoading) {
      body = const SkeletonList();
    } else if (async.hasError) {
      body = isSchoolDisconnected(async.error)
          ? SchoolConnectView(onConnected: reload)
          : MessageView.error(async.error!, title: '문항을 불러오지 못했어요', onRetry: reload);
    } else {
      body = _Fields(course: course, sheet: async.requireValue, first: first, onConfirm: onConfirm);
    }
    return BackScaffold(title: course.name, onBack: onBack, body: body);
  }
}

class _Fields extends ConsumerStatefulWidget {
  const _Fields({required this.course, required this.sheet, required this.first, required this.onConfirm});

  final EvaluationCourse course;
  final EvaluationSheet sheet;
  final EvaluationInput? first;
  final ValueChanged<EvaluationInput> onConfirm;

  @override
  ConsumerState<_Fields> createState() => _FieldsState();
}

class _FieldsState extends ConsumerState<_Fields> {
  late final List<Map<int, String>> _answers;
  late final List<List<TextEditingController>> _written;
  late final TextEditingController _good;
  late final TextEditingController _improve;
  late final TextEditingController _extra;
  late bool _secret;
  late bool _anonymous;
  late final String _first;

  String get _now => [
    _answers,
    for (final field in [..._written.expand((it) => it), _good, _improve, _extra]) field.text,
    _secret,
    _anonymous,
  ].toString();

  @override
  void initState() {
    super.initState();
    final (:form, :draft) = widget.sheet;
    final first = widget.first;
    final opinion = first?.opinion;
    final prefix = ref.read(appSettingsProvider).opinionPrefix;
    String join(String prefix, String? text) => [prefix, text ?? ''].where((it) => it.isNotEmpty).join(' ');
    SurveyInput? before(SurveyForm survey) =>
        first?.surveys.where((it) => it.instructor == survey.instructor).firstOrNull;
    _answers = [
      for (final survey in form.surveys) {...?(before(survey)?.answers ?? draft?.answers[survey.instructor])},
    ];
    _written = [
      for (final survey in form.surveys)
        [
          for (final index in survey.written.indexed.map((it) => it.$1))
            TextEditingController(text: before(survey)?.written[index]),
        ],
    ];
    _good = TextEditingController(text: opinion?.good ?? join(prefix.good, draft?.good));
    _improve = TextEditingController(text: opinion?.improve ?? join(prefix.improve, draft?.improve));
    _extra = TextEditingController(text: opinion?.extra);
    _secret = opinion?.secret ?? true;
    _anonymous = opinion?.anonymous ?? true;
    _first = _now;
  }

  @override
  void dispose() {
    for (final controller in [..._written.expand((it) => it), _good, _improve, _extra]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _confirm() => widget.onConfirm(
    EvaluationInput(
      surveys: [
        for (final (index, survey) in widget.sheet.form.surveys.indexed)
          SurveyInput(
            instructor: survey.instructor,
            answers: _answers[index],
            written: [for (final it in _written[index]) it.text.trim()],
          ),
      ],
      opinion: widget.course.hasOpinionLeft
          ? OpinionInput(
              good: _good.text.trim(),
              improve: _improve.text.trim(),
              extra: _extra.text.trim(),
              secret: _secret,
              anonymous: _anonymous,
            )
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final (:form, :draft) = widget.sheet;
    final hasOpinion = widget.course.hasOpinionLeft;
    final empty = [
      for (final (index, survey) in form.surveys.indexed)
        ...survey.questions.where((it) => !_answers[index].containsKey(it.number)),
    ].length;
    final short = hasOpinion && [_good, _improve].any((it) => OpinionInput.lengthOf(it.text) < OpinionInput.minLength);
    return LeaveGuard(
      isChanged: () => _now != _first,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                MutedText(
                  draft != null
                      ? '내 강의평으로 채울 수 있는 답만 넣었어요. 하나씩 확인하고 나머지를 골라 주세요.'
                      : form.reviewed
                      ? '답을 확인하고 나머지를 채워 주세요.'
                      : '강의평을 먼저 쓰면 답과 의견의 초안을 채워 드려요. 바로 답해도 돼요.',
                ),
                for (final (index, survey) in form.surveys.indexed) ..._survey(index, survey),
                if (hasOpinion) ..._opinion(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: [
                MutedText(
                  empty > 0
                      ? '문항 $empty개를 더 골라 주세요.'
                      : short
                      ? '좋았던 점과 개선할 점을 빈칸 빼고 ${OpinionInput.minLength}자 넘게 적어 주세요.'
                      : '아직 학교에 보내지 않아요. 목록에서 한 번에 등록해요.',
                  center: true,
                ),
                AppButton(label: '확인했어요', onPressed: empty > 0 || short ? null : _confirm),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _survey(int index, SurveyForm survey) {
    final textTheme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: AppSpace.s32),
      Text(keepWords('강의평가 · ${survey.instructor} 교수님'), style: textTheme.titleLarge),
      for (final question in survey.questions) ...[
        const SizedBox(height: AppSpace.s24),
        Text(keepWords('${question.number}. ${question.text}'), style: textTheme.bodyLarge),
        const SizedBox(height: AppSpace.s10),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final option in question.options)
              AppChip(
                label: option.label,
                selected: _answers[index][question.number] == option.value,
                onTap: () => setState(() => _answers[index][question.number] = option.value),
              ),
          ],
        ),
      ],
      for (final (at, text) in survey.written.indexed) ...[
        const SizedBox(height: AppSpace.s24),
        _text(text, _written[index][at], maxLength: 500),
      ],
    ];
  }

  List<Widget> _opinion() {
    final textTheme = Theme.of(context).textTheme;
    Widget count(TextEditingController controller) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s6),
      child: Text(
        '${OpinionInput.lengthOf(controller.text)} / ${OpinionInput.minLength}자 이상',
        textAlign: TextAlign.end,
        style: textTheme.bodyMedium,
      ),
    );
    return [
      const SizedBox(height: AppSpace.s32),
      Text('강의의견', style: textTheme.titleLarge),
      const SizedBox(height: AppSpace.s20),
      _text('좋았던 점', _good),
      count(_good),
      const SizedBox(height: AppSpace.s14),
      _text('개선할 점', _improve),
      count(_improve),
      const SizedBox(height: AppSpace.s14),
      _text('더 하고 싶은 말 (안 써도 돼요)', _extra),
      const SizedBox(height: AppSpace.s12),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('비밀글로 쓰기'),
        subtitle: const Text('교수님과 나만 볼 수 있어요'),
        value: _secret,
        onChanged: (value) => setState(() => _secret = value!),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('실명 숨기기'),
        subtitle: const Text('등록한 뒤에 고치거나 지울 수 없어요'),
        value: _anonymous,
        onChanged: (value) => setState(() => _anonymous = value!),
      ),
      const SizedBox(height: AppSpace.s8),
      if (_secret && _anonymous) const MutedText('둘 다 고르면 등록한 뒤에 나도 다시 볼 수 없어요.'),
      const MutedText('세종캠퍼스에 쓴 강의평과 비슷하게 쓰면 누가 썼는지 알아볼 수 있어요.'),
    ];
  }

  Widget _text(String label, TextEditingController controller, {int maxLength = 1000}) => AppTextField(
    label: label,
    controller: controller,
    keyboardType: TextInputType.multiline,
    textInputAction: TextInputAction.newline,
    maxLength: maxLength,
    minLines: 3,
    maxLines: 8,
    onChanged: (_) => setState(() {}),
  );
}
