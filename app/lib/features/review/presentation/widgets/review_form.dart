import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';

const _contentMax = 500;

/// 강의평 쓰기와 고치기. 올리는 버튼은 화면 아래에 있다.
class ReviewForm extends ConsumerStatefulWidget {
  const ReviewForm({
    super.key,
    required this.courseNumber,
    required this.heading,
    required this.submitLabel,
    required this.onSubmit,
    this.subheading,
    this.first,
  });

  final String courseNumber;
  final String heading;
  final String? subheading;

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
});

class _ReviewFormState extends ConsumerState<ReviewForm> with KeepsDraft<ReviewForm, _Draft> {
  late final _instructorText = TextEditingController(text: widget.first?.instructor);
  late final _content = TextEditingController(text: widget.first?.content);
  late String? _instructor = widget.first?.instructor;
  late int _rating = widget.first?.rating ?? 0;
  late Workload? _workload = widget.first?.workload;
  late ExamStyle? _exam = widget.first?.exam;
  bool _busy = false;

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
  );

  @override
  set draft(_Draft kept) {
    _instructorText.text = kept.instructorText;
    _content.text = kept.content;
    _instructor = kept.instructor;
    _rating = kept.rating;
    _workload = kept.workload;
    _exam = kept.exam;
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
        _instructor != first?.instructor ||
        _content.text != (first?.content ?? '');
  }

  Future<void> _submit(String instructor) async {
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // 그 학기에 열린 분반의 교수다. 받지 못했으면 직접 적는다. null은 받는 중이다
    final names = switch (ref.watch(instructorsProvider(widget.courseNumber))) {
      AsyncValue(:final value?) => value,
      AsyncValue(hasError: true) => const <String>[],
      _ => null,
    };
    // 하나뿐이면 고른 것으로 본다
    final instructor = (_instructor ?? (names?.length == 1 ? names!.single : '')).trim();
    final ready =
        !_busy &&
        instructor.isNotEmpty &&
        _rating > 0 &&
        _workload != null &&
        _exam != null &&
        _content.text.trim().isNotEmpty;
    return LeaveGuard(
      isChanged: _isChanged,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(widget.heading, style: textTheme.headlineMedium),
                if (widget.subheading case final subheading?) Text(subheading, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s24),
                _instructorField(names, instructor),
                const SizedBox(height: AppSpace.s24),
                const _Label('수업은 어땠어요?'),
                _RatingInput(value: _rating, onChanged: (value) => setState(() => _rating = value)),
                const SizedBox(height: AppSpace.s24),
                const _Label('과제'),
                _Chips([
                  for (final it in Workload.values)
                    AppChip(label: it.label, selected: _workload == it, onTap: () => setState(() => _workload = it)),
                ]),
                const SizedBox(height: AppSpace.s24),
                const _Label('시험'),
                _Chips([
                  for (final it in ExamStyle.values)
                    AppChip(label: it.label, selected: _exam == it, onTap: () => setState(() => _exam = it)),
                ]),
                const SizedBox(height: AppSpace.s24),
                AppTextField(
                  label: '어떤 수업이었어요?',
                  controller: _content,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLength: _contentMax,
                  minLines: 5,
                  maxLines: 10,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpace.s6),
                Text('${_content.text.length} / $_contentMax', textAlign: TextAlign.end, style: textTheme.bodyMedium),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(label: widget.submitLabel, onPressed: ready ? () => _submit(instructor) : null),
          ),
        ],
      ),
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
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold));
}

class _Chips extends StatelessWidget {
  const _Chips(this.chips);

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s10),
    child: Wrap(spacing: AppSpace.s8, runSpacing: AppSpace.s8, children: chips),
  );
}

/// 별 다섯 개 가운데 눌러 고른다.
class _RatingInput extends StatelessWidget {
  const _RatingInput({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    void pick(int n) {
      AppHaptics.select();
      onChanged(n);
    }

    return Row(
      children: [
        for (var n = 1; n <= 5; n++)
          Semantics(
            button: true,
            selected: value == n,
            label: '$n점',
            excludeSemantics: true,
            onTap: () => pick(n),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              onTap: () => pick(n),
              child: SizedBox.square(
                dimension: kMinInteractiveDimension,
                child: Center(
                  child: Text(
                    '★',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(fontSize: AppFont.s26, color: n <= value ? colors.fgBrand : colors.strokeWeak),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
