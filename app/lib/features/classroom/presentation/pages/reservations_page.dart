import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';
import '../providers/classroom_data_providers.dart';
import '../widgets/reservation_parts.dart';
import '../widgets/school_connect_view.dart';

/// 내 예약을 읽어 [builder]로 그린다. 학교 접속이 끊겼으면 먼저 잇는다.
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
          : MessageView(
              message: '내 예약을 불러오지 못했어요\n${errorMessageOf(async.error!)}',
              actionLabel: '다시 시도하기',
              onAction: reload,
            );
    } else if (currentOf(async) case final rows?) {
      body = builder(rows);
    } else {
      body = const Center(child: CircularProgressIndicator());
    }
    return BackScaffold(body: body);
  }
}

/// 다가오는 예약과 지난 예약.
class ReservationsPage extends StatelessWidget {
  const ReservationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ReservationsScaffold(
      builder: (rows) {
        final textTheme = Theme.of(context).textTheme;
        final now = seoulNow();
        String when(Reservation r) => '${r.slot.date.toIso8601String()}${r.slot.start}';
        final coming = rows.where((r) => !r.isOver(now)).toList()..sort((a, b) => when(a).compareTo(when(b)));
        final past = rows.where((r) => r.isOver(now)).toList()..sort((a, b) => when(b).compareTo(when(a)));
        if (rows.isEmpty) {
          return MessageView(
            message: '강의실을 예약하면 여기에서 볼 수 있어요.',
            actionLabel: '강의실 찾기',
            onAction: () => context.pushReplacement('/classrooms'),
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.s32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s16),
              child: Text(keepWords('내 예약'), style: textTheme.headlineMedium),
            ),
            if (coming.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
                child: MutedText('강의실을 예약하면 여기에서 볼 수 있어요.'),
              ),
            for (final reservation in coming) ...[
              const SectionGap(),
              Padding(
                padding: const EdgeInsets.all(AppSpace.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s8,
                  children: [
                    Text(
                      reservation.confirmed ? '확정됐어요' : '학교가 확인하고 있어요',
                      style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand),
                    ),
                    InfoRows.reservation(reservation),
                    const Divider(height: 24),
                    VisitGuide(number: reservation.number),
                    const MutedText('예약을 취소하려면 수업과에 알려 주세요.'),
                  ],
                ),
              ),
            ],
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
                  for (final r in past)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(roomLabel(r.building, r.room), style: textTheme.bodyLarge),
                          Text('${r.slot.date.year}년 ${slotLabel(r.slot)}', style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
