import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/write_buttons.dart';
import '../../../timetable/domain/entities/timetable.dart' show Term;
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import 'review_style.dart';
import 'star_row.dart';

const _contentMax = 500;

/// 강의평 쓰기와 고치기. 올리는 버튼은 화면 아래에 있다.
class ReviewForm extends ConsumerStatefulWidget {
  const ReviewForm({
    super.key,
    required this.courseNumber,
    required this.submitLabel,
    required this.onSubmit,
    this.takenIn,
    this.first,
  });

  final String courseNumber;

  /// 미리 골라 둘 수강 학기.
  final Term? takenIn;

  /// 고치는 중이면 전에 쓴 내용.
  final ReviewDraft? first;
  final String submitLabel;
  final Future<void> Function(ReviewDraft draft) onSubmit;

  @override
  ConsumerState<ReviewForm> createState() => _ReviewFormState();
}

typedef _Draft = ({
  String instructorText,
  String content,
  String? instructor,
  int rating,
  Workload? workload,
  ExamStyle? exam,
  Teamwork? teamwork,
  Grading? grading,
  Attendance? attendance,
  Term? term,
});

class _ReviewFormState extends ConsumerState<ReviewForm> with KeepsDraft<ReviewForm, _Draft> {
  late final _instructorText = TextEditingController(text: widget.first?.instructor);
  late final _content = TextEditingController(text: widget.first?.content);
  late String? _instructor = widget.first?.instructor;
  late int _rating = widget.first?.rating ?? 0;
  late Workload? _workload = widget.first?.workload;
  late ExamStyle? _exam = widget.first?.exam;
  late Teamwork? _teamwork = widget.first?.teamwork;
  late Grading? _grading = widget.first?.grading;
  late Attendance? _attendance = widget.first?.attendance;
  late Term? _term = widget.takenIn;
  bool _busy = false;

  /// 올리기를 눌렀는데 빠진 것이 있었다. 그때부터 빠진 칸에 까닭을 보인다.
  bool _tried = false;

  // 꼭 채워야 하는 칸. 빠졌으면 그 자리로 옮긴다
  final _instructorKey = GlobalKey();
  final _ratingKey = GlobalKey();
  final _contentKey = GlobalKey();
  final _workloadKey = GlobalKey();
  final _examKey = GlobalKey();

  @override
  String get draftName => '강의평 ${widget.courseNumber}';

  @override
  _Draft get draft => (
    instructorText: _instructorText.text,
    content: _content.text,
    instructor: _instructor,
    rating: _rating,
    workload: _workload,
    exam: _exam,
    teamwork: _teamwork,
    grading: _grading,
    attendance: _attendance,
    term: _term,
  );

  @override
  set draft(_Draft kept) {
    _instructorText.text = kept.instructorText;
    _content.text = kept.content;
    _instructor = kept.instructor;
    _rating = kept.rating;
    _workload = kept.workload;
    _exam = kept.exam;
    _teamwork = kept.teamwork;
    _grading = kept.grading;
    _attendance = kept.attendance;
    _term = kept.term;
  }

  @override
  void dispose() {
    _instructorText.dispose();
    _content.dispose();
    super.dispose();
  }

  bool _isChanged() {
    final first = widget.first;
    return _rating != (first?.rating ?? 0) ||
        _workload != first?.workload ||
        _exam != first?.exam ||
        _teamwork != first?.teamwork ||
        _grading != first?.grading ||
        _attendance != first?.attendance ||
        _term != widget.takenIn ||
        _instructor != first?.instructor ||
        _content.text != (first?.content ?? '');
  }

  Future<void> _submit(String instructor) async {
    final missing = [
      if (instructor.isEmpty) _instructorKey,
      if (_rating == 0) _ratingKey,
      if (_content.text.trim().isEmpty) _contentKey,
      if (_workload == null) _workloadKey,
      if (_exam == null) _examKey,
    ].firstOrNull;
    if (missing != null) {
      AppHaptics.error();
      setState(() => _tried = true);
      await Scrollable.ensureVisible(
        missing.currentContext!,
        alignment: .2,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.normal,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.onSubmit(
        ReviewDraft(
          courseNumber: widget.courseNumber,
          instructor: instructor,
          rating: _rating,
          workload: _workload!,
          exam: _exam!,
          content: _content.text.trim(),
          teamwork: _teamwork,
          grading: _grading,
          attendance: _attendance,
          term: _term,
        ),
      );
      AppHaptics.success();
    } catch (error) {
      AppHaptics.error();
      if (!mounted) return;
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _busy = false);
    }
  }

  Future<void> _pickTerm(List<Term> terms) async {
    // 창을 닫은 것과 고르지 않겠다고 한 것을 나누려고 한 번 감싼다
    final picked = await showChoiceSheet<({Term? term})>(
      context,
      title: '언제 들었어요?',
      selected: (term: _term),
      choices: [
        (value: (term: null), label: '고르지 않을게요', detail: null),
        for (final it in terms) (value: (term: it), label: termLabel(it), detail: null),
      ],
    );
    if (picked != null && mounted) setState(() => _term = picked.term);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 그 학기에 열린 분반의 교수다. 받지 못했으면 직접 적는다. null은 받는 중이다
    final names = switch (ref.watch(instructorsProvider(widget.courseNumber))) {
      AsyncValue(:final value?) => value,
      AsyncValue(hasError: true) => const <String>[],
      _ => null,
    };
    // 하나뿐이면 고른 것으로 본다
    final instructor = (_instructor ?? (names?.length == 1 ? names!.single : '')).trim();
    // 학기는 고르지 않아도 되는 값이라, 받지 못하면 이미 고른 학기만 보인다
    final received = ref.watch(writableCoursesProvider).value?.terms ?? const [];
    final terms = [if (_term case final it? when !received.contains(it)) it, ...received];
    return LeaveGuard(
      isChanged: _isChanged,
      child: Column(
        children: [
          Expanded(
            // 빠진 칸으로 옮길 수 있게 보이지 않는 칸도 모두 만들어 둔다
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Field(
                    key: _instructorKey,
                    missing: _tried && instructor.isEmpty ? '교수님을 알려 주세요.' : null,
                    child: _instructorField(names, instructor),
                  ),
                  const SizedBox(height: AppSpace.s24),
                  _Field(
                    key: _ratingKey,
                    missing: _tried && _rating == 0 ? '별점을 골라 주세요.' : null,
                    child: _RatingInput(value: _rating, onChanged: (value) => setState(() => _rating = value)),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  _Field(
                    key: _contentKey,
                    missing: _tried && _content.text.trim().isEmpty ? '어떤 수업이었는지 적어 주세요.' : null,
                    child: _contentField(),
                  ),
                  const SizedBox(height: AppSpace.s12),
                  const Divider(),
                  if (terms.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s24),
                    const _Label('언제 들었어요?'),
                    const SizedBox(height: AppSpace.s6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PickButton(
                        label: switch (_term) {
                          final it? => termLabel(it),
                          null => '고르지 않을게요',
                        },
                        color: colors.fgNeutral,
                        filled: true,
                        onPressed: () => _pickTerm(terms),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s24),
                  _Field(
                    key: _workloadKey,
                    missing: _tried && _workload == null ? '과제가 얼마나 많았는지 골라 주세요.' : null,
                    child: _Choices(
                      title: '과제는 어땠어요?',
                      values: Workload.values,
                      labelOf: (it) => it.label,
                      value: _workload,
                      onChanged: (it) => setState(() => _workload = it),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s24),
                  _Choices(
                    title: '조모임은 어땠어요?',
                    optional: true,
                    values: Teamwork.values,
                    labelOf: (it) => it.label,
                    value: _teamwork,
                    onChanged: (it) => setState(() => _teamwork = it),
                  ),
                  const SizedBox(height: AppSpace.s24),
                  _Choices(
                    title: '성적은 어떻게 줘요?',
                    optional: true,
                    values: Grading.values,
                    labelOf: (it) => it.label,
                    value: _grading,
                    onChanged: (it) => setState(() => _grading = it),
                  ),
                  const SizedBox(height: AppSpace.s24),
                  _Choices(
                    title: '출석은 어떻게 확인해요?',
                    optional: true,
                    values: Attendance.values,
                    labelOf: (it) => it.label,
                    value: _attendance,
                    onChanged: (it) => setState(() => _attendance = it),
                  ),
                  const SizedBox(height: AppSpace.s24),
                  _Field(
                    key: _examKey,
                    missing: _tried && _exam == null ? '시험을 몇 번 봤는지 골라 주세요.' : null,
                    child: _Choices(
                      title: '시험은 몇 번 봐요?',
                      values: ExamStyle.values,
                      labelOf: (it) => it.label,
                      value: _exam,
                      onChanged: (it) => setState(() => _exam = it),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(label: widget.submitLabel, onPressed: _busy ? null : () => _submit(instructor)),
          ),
        ],
      ),
    );
  }

  Widget _contentField() {
    final colors = context.colors;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s6,
      children: [
        SizedBox(
          height: 176,
          child: Semantics(
            label: '어떤 수업이었어요?',
            child: TextField(
              controller: _content,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              maxLength: _contentMax,
              expands: true,
              maxLines: null,
              autocorrect: false,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (_) => setState(() {}),
              style: reviewText(context, size: AppFont.s15, line: 22),
              decoration: InputDecoration(
                hintText: '어떤 수업이었어요?',
                hintStyle: reviewText(context, size: AppFont.s15, line: 22, color: colors.fgSubtle),
                counterText: '',
                filled: true,
                fillColor: colors.bgNeutralWeak,
                contentPadding: const EdgeInsets.all(AppSpace.s10),
                enabledBorder: border(colors.strokeWeak, 1),
                focusedBorder: border(colors.fgNeutral, 2),
              ),
            ),
          ),
        ),
        Text(
          '${_content.text.length} / $_contentMax',
          textAlign: TextAlign.end,
          style: reviewText(context, size: AppFont.s13, line: 18, color: colors.fgSubtle),
        ),
      ],
    );
  }

  Widget _instructorField(List<String>? names, String selected) {
    if (names == null) return const _Label('교수님을 불러오고 있어요');
    if (names.isEmpty) {
      return AppTextField(
        label: '교수님',
        controller: _instructorText,
        maxLength: 50,
        onChanged: (value) => setState(() => _instructor = value),
      );
    }
    // 고치는 중이면 전에 고른 교수가 목록에 없어도 고른 채로 보여 준다
    final before = widget.first?.instructor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Label('교수님'),
        _Chips([
          for (final name in [if (before != null && !names.contains(before)) before, ...names])
            AppChip(label: name, selected: selected == name, onTap: () => setState(() => _instructor = name)),
        ]),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.note});

  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: text,
      children: [
        if (note case final note?)
          TextSpan(
            text: '  ${keepWords(note)}',
            style: TextStyle(fontSize: AppFont.s12, fontWeight: AppFont.regular, color: context.colors.fgSubtle),
          ),
      ],
    ),
    style: reviewText(context, bold: true),
  );
}

/// 꼭 채워야 하는 칸. [missing]은 채우지 않고 올리려 했을 때 아래에 보이는 글이다.
class _Field extends StatelessWidget {
  const _Field({super.key, required this.missing, required this.child});

  final String? missing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      child,
      if (missing case final missing?)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s8),
          child: Semantics(
            liveRegion: true,
            child: Text(missing, style: reviewText(context, color: context.colors.fgCritical)),
          ),
        ),
    ],
  );
}

class _Chips extends StatelessWidget {
  const _Chips(this.chips);

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s8),
    child: Wrap(spacing: AppSpace.s8, runSpacing: AppSpace.s8, children: chips),
  );
}

/// 하나를 고르는 물음. [optional]이면 고른 것을 다시 눌러 푼다.
class _Choices<T extends Enum> extends StatelessWidget {
  const _Choices({
    required this.title,
    required this.values,
    required this.labelOf,
    required this.value,
    required this.onChanged,
    this.optional = false,
  });

  final String title;
  final List<T> values;
  final String Function(T value) labelOf;
  final T? value;
  final ValueChanged<T?> onChanged;
  final bool optional;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Label(title, note: optional ? '고르지 않아도 돼요' : null),
      _Chips([
        for (final it in values)
          AppChip(
            label: labelOf(it),
            selected: value == it,
            onTap: () => onChanged(optional && value == it ? null : it),
          ),
      ]),
    ],
  );
}

/// 별 다섯 개 가운데 눌러 고른다.
class _RatingInput extends StatelessWidget {
  const _RatingInput({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    void pick(int n) {
      AppHaptics.select();
      onChanged(n);
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '수업은 어땠어요?',
      child: Row(
        children: [
          for (var n = 1; n <= 5; n++)
            Semantics(
              button: true,
              selected: value == n,
              label: '$n점',
              excludeSemantics: true,
              onTap: () => pick(n),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.r2),
                onTap: () => pick(n),
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(child: StarRow(n <= value ? 1 : 0, size: 29, count: 1)),
                ),
              ),
            ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: ExcludeSemantics(
              child: Text('$value / 5', style: reviewText(context, color: context.colors.fgSubtle)),
            ),
          ),
        ],
      ),
    );
  }
}
