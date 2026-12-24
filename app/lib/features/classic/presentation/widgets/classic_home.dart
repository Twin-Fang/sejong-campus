import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/reservation_parts.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../classic_providers.dart';
import '../../domain/entities/classic.dart';
import '../classic_labels.dart';

/// 몇 권이 남았는지, 예약한 시험, SW코딩 졸업인증 안내.
class ClassicHome extends StatelessWidget {
  const ClassicHome({
    super.key,
    required this.progress,
    required this.exams,
    required this.onReload,
    required this.onStart,
  });

  final AsyncValue<ClassicProgress> progress;
  final AsyncValue<List<ClassicExam>> exams;
  final VoidCallback onReload;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        if (progress.hasValue && !progress.isReloading)
          _progress(context, progress.requireValue)
        else
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Loadable(value: progress, onRetry: onReload, builder: (_) => const SizedBox.shrink()),
          ),
        const SectionGap(),
        const Padding(padding: EdgeInsets.all(AppSpace.s20), child: _CodingGuide()),
      ],
    );
  }

  Widget _progress(BuildContext context, ClassicProgress data) {
    final textTheme = Theme.of(context).textTheme;
    final (:areas, :reservations) = data;
    final left = areas.fold(0, (sum, area) => sum + area.left);
    final total = areas.fold(0, (sum, area) => sum + area.required);
    final noExam = exams.value?.isEmpty ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s8,
            children: [
              Text(keepWords(left > 0 ? '고전 $left권을 더 인증하면 돼요' : '고전독서 인증을 모두 채웠어요'), style: textTheme.headlineMedium),
              MutedText('$total권 가운데 ${total - left}권을 인증했어요.'),
            ],
          ),
        ),
        for (final reservation in reservations) ...[
          const SectionGap(),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: _Reserved(reservation: reservation, onChanged: onReload),
          ),
        ],
        if (reservations.isNotEmpty) const SectionGap(),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s20,
            children: [
              for (final area in areas) _AreaRow(area: area),
              if (left > 0 && noExam)
                const MutedText('지금은 한 달 안에 열리는 시험이 없어요. 새 시험이 열리면 여기에서 예약할 수 있어요.')
              else if (left > 0)
                AppButton(
                  label: reservations.isEmpty ? '시험 볼 책 고르기' : '다른 시험 예약하기',
                  neutral: reservations.isNotEmpty,
                  onPressed: onStart,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AreaRow extends StatelessWidget {
  const _AreaRow({required this.area});

  final ClassicArea area;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final done = area.left == 0;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.s12,
            children: [
              Text(area.name, style: textTheme.bodyLarge),
              Text(
                done ? '다 채웠어요' : '${area.left}권 남았어요',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: AppFont.bold,
                  color: done ? colors.fgSubtle : colors.fgBrand,
                ),
              ),
            ],
          ),
          Row(
            spacing: AppSpace.s4,
            children: [
              for (var i = 0; i < area.required; i++)
                Expanded(
                  child: Container(
                    height: AppSpace.s10,
                    decoration: BoxDecoration(
                      color: i < area.certified ? colors.fgBrand : colors.bgNeutralWeak,
                      borderRadius: BorderRadius.circular(AppRadius.r1),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Reserved extends ConsumerStatefulWidget {
  const _Reserved({required this.reservation, required this.onChanged});

  final ClassicReservation reservation;
  final VoidCallback onChanged;

  @override
  ConsumerState<_Reserved> createState() => _ReservedState();
}

class _ReservedState extends ConsumerState<_Reserved> {
  bool _busy = false;

  Future<void> _cancel() async {
    final reservation = widget.reservation;
    final when = '${dateLabel(reservation.date)} ${reservation.start}~${reservation.end}';
    final confirmed = await showConfirmDialog(
      context,
      title: '예약을 취소할까요?',
      message: '${reservation.title}\n$when',
      confirmLabel: '예약 취소하기',
    );
    if (!confirmed || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(classicRepositoryProvider).cancel(reservation.id!);
      if (mounted) showNotice(context, '예약을 취소했어요');
    } catch (error) {
      if (mounted && !isSchoolDisconnected(error)) showErrorNotice(context, errorMessageOf(error));
    } finally {
      // 취소됐는지 모를 때도 학교의 내역을 다시 읽으면 알 수 있다
      if (mounted) {
        setState(() => _busy = false);
        widget.onChanged();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservation = widget.reservation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        Text('예약했어요', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand)),
        InfoRows([
          ('책', reservation.title),
          ('시간', '${dateLabel(reservation.date)} ${reservation.start}~${reservation.end}'),
          ('장소', reservation.place),
        ]),
        MutedText('신분증을 챙겨 ${reservation.start} 전에 들어가 주세요. 시험을 보지 않으면 한 달 동안 예약할 수 없어요.'),
        if (reservation.cancelable)
          AppButton(label: _busy ? '취소하고 있어요' : '예약 취소하기', neutral: true, onPressed: _busy ? null : _cancel)
        else
          const MutedText('시험 당일에는 취소할 수 없어요.'),
      ],
    );
  }
}

class _CodingGuide extends StatelessWidget {
  const _CodingGuide();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        Text('SW코딩 졸업인증', style: Theme.of(context).textTheme.titleLarge),
        const MutedText('TOSC 시험에서 인공지능융합대학은 3급, 다른 단과대학은 5급까지 받으면 통과해요. 응시료는 3~5급이 10,000원, 1~2급이 15,000원이에요.'),
        const MutedText('과목으로도 인증받을 수 있어요. 인공지능융합대학은 고급C프로그래밍및실습 B0 이상, 다른 단과대학은 K-MOOC:코딩과스토리텔링이에요.'),
        AppButton(
          label: 'TOSC에서 접수하기',
          neutral: true,
          onPressed: () async {
            if (!await openWebLink(toscUrl) && context.mounted) showErrorNotice(context, '페이지를 열지 못했어요');
          },
        ),
      ],
    );
  }
}
