import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';

/// 이름표와 값 한 줄씩.
class InfoRows extends StatelessWidget {
  const InfoRows(this.rows, {super.key});

  InfoRows.reservation(Reservation reservation, {super.key})
    : rows = [
        ('강의실', roomLabel(reservation.building, reservation.room)),
        ('시간', slotLabel(reservation.slot)),
        ('인원', '${reservation.slot.people}명'),
      ];

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final (label, value) in rows)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s12,
                children: [
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(72),
                    child: Text(label, style: textTheme.bodyMedium),
                  ),
                  Expanded(child: Text(value, style: textTheme.bodyLarge)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 예약한 뒤 수업과에서 할 일.
class VisitGuide extends StatelessWidget {
  const VisitGuide({super.key, required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s16,
      children: [
        Text(keepWords('강의실을 쓰기 전까지 수업과에 들러 주세요'), style: textTheme.titleLarge),
        const GuideStep(1, '학생회관 2층 수업과로 가요'),
        const GuideStep(2, '사용허가서를 작성해요', detail: '적을 내용을 미리 채워 뒀어요. 보고 옮겨 적으면 돼요.'),
        AppButton(
          label: '사용허가서에 적을 내용 보기',
          neutral: true,
          onPressed: () => context.push('/classrooms/reservations/$number'),
        ),
      ],
    );
  }
}

/// 신청하기 전에 읽을 유의사항과 읽었다는 표시.
class ReadNotes extends StatelessWidget {
  const ReadNotes({super.key, required this.notes, required this.read, required this.onChanged});

  final List<String> notes;
  final bool read;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(keepWords('쓰기 전에 알아 두세요'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s8),
        for (final note in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: Text(keepWords('· $note'), style: textTheme.bodyMedium),
          ),
        CheckboxListTile(
          value: read,
          onChanged: (value) => onChanged(value ?? false),
          title: Text(keepWords('유의사항을 읽었어요'), style: textTheme.bodyLarge),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}

/// 예약한 뒤 할 일 하나.
class GuideStep extends StatelessWidget {
  const GuideStep(this.order, this.text, {super.key, this.detail});

  final int order;
  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final detail = this.detail;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s12,
      children: [
        CircleAvatar(
          radius: MediaQuery.textScalerOf(context).scale(14),
          backgroundColor: context.colors.fgBrand,
          child: Text('$order', style: textTheme.bodyLarge?.copyWith(color: AppColors.onSolid)),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(keepWords(text), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
              if (detail != null) Text(keepWords(detail), style: textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
