import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../space/domain/entities/space.dart';
import '../../../space/presentation/providers/space_data_providers.dart';
import '../../../space/presentation/space_labels.dart';
import '../../../space/presentation/widgets/space_reserved.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';
import '../providers/classroom_data_providers.dart';
import '../widgets/reservation_parts.dart';
import '../widgets/school_connect_view.dart';

/// 내 강의실 예약을 읽어 [builder]로 그린다. 학교 접속이 끊겼으면 먼저 잇는다.
class ReservationsScaffold extends ConsumerWidget {
  const ReservationsScaffold({super.key, required this.builder});

  final Widget Function(List<Reservation> reservations) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(reservationsProvider);
    void reload() => ref.invalidate(reservationsProvider);
    final Widget body;
    if (async.hasError && !async.isLoading) {
      body = isSchoolDisconnected(async.error)
          ? SchoolConnectView(onConnected: reload)
          : MessageView.error(async.error!, title: '내 예약을 불러오지 못했어요', onRetry: reload);
    } else if (currentOf(async) case final rows?) {
      body = builder(rows);
    } else {
      body = const SkeletonSections();
    }
    return BackScaffold(title: '내 예약', body: body);
  }
}

/// 다가오는 예약과 지난 예약. 강의실은 수업과, 스터디룸과 S-Lounge는 학술정보원의 내역이라 따로 읽고,
/// 한쪽을 못 읽어도 다른 쪽은 보인다.
class ReservationsPage extends ConsumerWidget {
  const ReservationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classrooms = ref.watch(reservationsProvider), spaces = ref.watch(spaceReservationsProvider);
    void reloadClassrooms() => ref.invalidate(reservationsProvider);
    void reloadSpaces() => ref.invalidate(spaceReservationsProvider);
    void reload() {
      reloadClassrooms();
      reloadSpaces();
    }

    final Widget body;
    // 취소한 뒤 다시 읽는 동안 앞의 예약이 남아 있으면 또 취소할 수 있어 비운다
    if (classrooms.isLoading || spaces.isLoading) {
      body = const SkeletonSections();
    } else if (isSchoolDisconnected(classrooms.error) || isSchoolDisconnected(spaces.error)) {
      body = SchoolConnectView(onConnected: reload);
    } else if (classrooms.hasError && spaces.hasError) {
      body = MessageView.error(classrooms.error!, title: '내 예약을 불러오지 못했어요', onRetry: reload);
    } else {
      body = _ReservationList(
        classrooms: classrooms.hasError ? const [] : classrooms.requireValue,
        spaces: spaces.hasError ? (reservations: const [], incomplete: false) : spaces.requireValue,
        failed: [
          if (classrooms.error case final error?)
            SectionFailed('강의실 예약을 불러오지 못했어요. ${errorMessageOf(error)}', onRetry: reloadClassrooms),
          if (spaces.error case final error?)
            SectionFailed('스터디룸과 S-Lounge 예약을 불러오지 못했어요. ${errorMessageOf(error)}', onRetry: reloadSpaces),
        ],
      );
    }
    return BackScaffold(title: '내 예약', body: body);
  }
}

const _emptyMessage = '공간을 예약하면 여기에서 볼 수 있어요.';

class _ReservationList extends StatelessWidget {
  const _ReservationList({required this.classrooms, required this.spaces, required this.failed});

  final List<Reservation> classrooms;
  final MySpaces spaces;

  /// 불러오지 못한 쪽의 안내.
  final List<Widget> failed;

  @override
  Widget build(BuildContext context) {
    final now = seoulNow();
    String when(DateTime date, String start) => '${date.toIso8601String()}$start';
    final coming = [
      for (final r in classrooms)
        if (!r.isOver(now)) (when: when(r.slot.date, r.slot.start), view: _ClassroomReserved(r) as Widget),
      for (final r in spaces.reservations)
        if (!r.isPast(now)) (when: when(r.date, r.start), view: SpaceReserved(reservation: r)),
    ]..sort((a, b) => a.when.compareTo(b.when));
    final past = [
      for (final r in classrooms)
        if (r.isOver(now))
          (
            when: when(r.slot.date, r.slot.start),
            name: roomLabel(r.building, r.room),
            time: '${r.slot.date.year}년 ${slotLabel(r.slot)}',
            ended: '',
          ),
      for (final r in spaces.reservations)
        if (r.isPast(now))
          (when: when(r.date, r.start), name: r.label, time: '${r.date.year}년 ${r.time}', ended: r.status.label),
    ]..sort((a, b) => b.when.compareTo(a.when));
    final notices = [
      ...failed,
      if (spaces.incomplete) ...const [
        MutedText('스터디룸과 S-Lounge 예약 중에 여기에서 보여 드리지 못한 것이 있어요. 학술정보원 홈페이지에서 확인해 주세요.'),
        LibraryButton('학술정보원에서 확인하기'),
      ],
    ];
    if (coming.isEmpty && past.isEmpty && notices.isEmpty) {
      return MessageView(
        message: _emptyMessage,
        actionLabel: '공간 찾기',
        onAction: () => context.pushReplacement('/classrooms'),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        PermitToday(classrooms),
        if (notices.isNotEmpty || coming.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s12,
              children: notices.isEmpty ? const [MutedText(_emptyMessage)] : notices,
            ),
          ),
        for (final it in coming) ...[const SectionGap(), it.view],
        if (past.isNotEmpty) ...[
          const SectionGap(),
          ExpansionTile(
            title: Text('지난 예약 ${past.length}건', style: textTheme.bodyLarge),
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            childrenPadding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final it in past)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                  child: Row(
                    spacing: AppSpace.s12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.name, style: textTheme.bodyLarge),
                            Text(it.time, style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      if (it.ended.isNotEmpty) Text(it.ended, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ClassroomReserved extends StatelessWidget {
  const _ClassroomReserved(this.reservation);

  final Reservation reservation;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        Text(
          reservation.confirmed ? '확정됐어요' : '학교가 확인하고 있어요',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand),
        ),
        InfoRows.reservation(reservation),
        const Divider(height: 24),
        VisitGuide(number: reservation.number),
        const MutedText('예약을 취소하려면 수업과에 알려 주세요.'),
      ],
    ),
  );
}
