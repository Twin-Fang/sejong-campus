import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/widgets/step_bar.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/classic.dart';
import '../classic_labels.dart';
import '../providers/classic_data_providers.dart';
import 'picked_bar.dart';

const _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

/// 시험이 있는 날과 시간 고르기.
class ExamPicker extends ConsumerStatefulWidget {
  const ExamPicker({super.key, required this.exams, required this.picked, required this.onPick, required this.onNext});

  final AsyncValue<List<ClassicExam>> exams;
  final ClassicExam? picked;
  final ValueChanged<ClassicExam?> onPick;
  final VoidCallback onNext;

  @override
  ConsumerState<ExamPicker> createState() => _ExamPickerState();
}

class _ExamPickerState extends ConsumerState<ExamPicker> {
  final _times = GlobalKey();
  late DateTime? _date = widget.picked?.date;

  void _pickDate(DateTime date) {
    AppHaptics.select();
    setState(() => _date = date);
    widget.onPick(null);
    // 시간은 달력 아래에 나온다. 화면 밖에 있지 않게 내린다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final times = _times.currentContext;
      if (times != null && times.mounted) Scrollable.ensureVisible(times, alignment: 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final picked = widget.picked;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StepBar(step: 2, total: 3),
                const SizedBox(height: AppSpace.s20),
                Text(keepWords('언제 볼까요?'), style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: AppSpace.s8),
                Loadable(value: widget.exams, onRetry: () => ref.invalidate(classicExamsProvider), builder: _calendar),
              ],
            ),
          ),
        ),
        if (picked != null)
          PickedBar(
            title: '${dateLabel(picked.date)} ${picked.start}',
            detail: picked.place,
            action: '예약 내용 확인하기',
            onNext: widget.onNext,
          ),
      ],
    );
  }

  Widget _calendar(List<ClassicExam> exams) {
    final open = {
      for (final exam in exams)
        if (exam.isOpen) exam.date,
    };
    if (open.isEmpty) return const MutedText('한 달 안에 자리가 남은 시험이 없어요. 새 시험이 열리면 여기에서 예약할 수 있어요.');
    final dates = {for (final exam in exams) exam.date};
    final months = {for (final date in dates) DateTime(date.year, date.month)};
    final date = _date;
    final times = exams.where((exam) => exam.date == date).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MutedText('색이 있는 날에 시험을 볼 수 있어요.'),
        for (final month in months) ..._month(month, dates, open),
        if (date != null && times.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s24),
          Column(
            key: _times,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s12,
            children: [
              Text(dateLabel(date), style: Theme.of(context).textTheme.bodyLarge),
              LayoutBuilder(
                builder: (_, box) => Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: [
                    for (final exam in times) SizedBox(width: (box.maxWidth - AppSpace.s8 * 2) / 3, child: _time(exam)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// 시험이 있는 첫 주부터 마지막 주까지. 일요일부터 시작한다.
  List<Widget> _month(DateTime month, Set<DateTime> dates, Set<DateTime> open) {
    final lead = month.weekday % 7;
    final last = DateTime(month.year, month.month + 1, 0).day;
    final cells = [
      ...List<DateTime?>.filled(lead, null),
      for (var i = 1; i <= last; i++) DateTime(month.year, month.month, i),
    ];
    final weeks = [
      for (var i = 0; i < cells.length; i += 7) [for (var j = i; j < i + 7; j++) j < cells.length ? cells[j] : null],
    ];
    final first = weeks.indexWhere((week) => week.any(dates.contains));
    final end = weeks.lastIndexWhere((week) => week.any(dates.contains));
    final textTheme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: AppSpace.s20),
      Text('${month.month}월', style: textTheme.bodyLarge),
      const SizedBox(height: AppSpace.s8),
      ExcludeSemantics(
        child: Row(
          children: [
            for (final name in _weekdays)
              Expanded(
                child: Center(
                  child: Text(name, style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s13)),
                ),
              ),
          ],
        ),
      ),
      for (final week in weeks.sublist(first, end + 1))
        Row(
          children: [for (final day in week) Expanded(child: Center(child: _day(day, open.contains(day))))],
        ),
    ];
  }

  Widget _day(DateTime? day, bool isOpen) {
    final colors = context.colors;
    final selected = day != null && day == _date;
    // 동그라미 안에서 넘치지 않게 글자 크기를 묶는다
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(
      fontWeight: isOpen ? AppFont.bold : AppFont.regular,
      color: selected ? AppColors.onSolid : (isOpen ? colors.fgBrand : colors.fgSubtle),
    );
    final label = SizedBox.square(
      dimension: 44,
      child: day == null
          ? null
          : Center(
              child: Text('${day.day}', textScaler: scaler, style: style),
            ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: !isOpen
          ? ExcludeSemantics(child: label)
          : Semantics(
              button: true,
              selected: selected,
              label: dateLabel(day!),
              excludeSemantics: true,
              onTap: () => _pickDate(day),
              child: Material(
                color: selected ? colors.fgBrand : colors.bgBrandWeak,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: () => _pickDate(day), child: label),
              ),
            ),
    );
  }

  Widget _time(ClassicExam exam) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final selected = exam.id != null && exam.id == widget.picked?.id;
    final color = selected ? AppColors.onSolid : (exam.isOpen ? null : colors.fgSubtle);
    final seats = exam.isOpen
        ? '${exam.capacity - exam.applied}자리 남음'
        : (exam.applied >= exam.capacity ? '다 찼어요' : '마감됐어요');
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: exam.isOpen,
        selected: selected,
        child: Material(
          color: selected ? colors.fgBrand : (exam.isOpen ? colors.bgNeutralWeak : Colors.transparent),
          borderRadius: BorderRadius.circular(AppRadius.r3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: exam.isOpen
                ? () {
                    AppHaptics.select();
                    widget.onPick(exam);
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s10),
              child: Column(
                children: [
                  Text(exam.start, style: textTheme.titleLarge?.copyWith(color: color)),
                  Text(
                    seats,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s13, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
