import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../classroom/presentation/widgets/reservation_parts.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/space.dart';
import '../space_labels.dart';

/// 예약한 뒤 지킬 일. 함께 쓰는 사람은 방금 적은 것을 그대로 보인다.
class SpaceDoneView extends StatelessWidget {
  const SpaceDoneView({super.key, required this.reservation, required this.companions});

  final SpaceReservation reservation;
  final List<Companion> companions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AuthLayout(
      footer: [AppButton(label: '내 예약 보기', onPressed: () => context.pushReplacement('/classrooms/reservations'))],
      children: [
        Text(keepWords('예약했어요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        const MutedText('이제 한 가지만 지키면 돼요.'),
        const SizedBox(height: AppSpace.s28),
        Text(keepWords('${reservation.gateTime}까지 모두 게이트를 지나 주세요'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s16),
        const GuideStep(1, '학술정보원 게이트를 지나요', detail: '함께 쓰는 모두가 지나야 해요. 그날 한 번이라도 출입했으면 돼요.'),
        const SizedBox(height: AppSpace.s16),
        GuideStep(
          2,
          '${reservation.kind.floor}층 ${reservation.label}에 들어가요',
          detail: '${reservation.start}부터 ${reservation.end}까지 쓸 수 있어요.',
        ),
        const SizedBox(height: AppSpace.s16),
        const MutedText('지키지 않으면 내역에 예약부도로 남아요.'),
        const SizedBox(height: AppSpace.s28),
        Text(keepWords('예약 내용'), style: textTheme.titleLarge),
        InfoRows([
          ('장소', reservation.place),
          ('시간', reservation.time),
          ('인원', '${companions.length + 1}명 (${['나', for (final one in companions) one.name].join(', ')})'),
        ]),
      ],
    );
  }
}
