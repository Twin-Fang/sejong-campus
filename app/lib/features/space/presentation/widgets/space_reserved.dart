import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/reservation_parts.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/space.dart';
import '../../space_providers.dart';
import '../providers/space_data_providers.dart';
import '../space_labels.dart';

/// 내 예약의 스터디룸이나 S-Lounge 하나. 여기에서 취소한다.
class SpaceReserved extends ConsumerStatefulWidget {
  const SpaceReserved({super.key, required this.reservation});

  final SpaceReservation reservation;

  @override
  ConsumerState<SpaceReserved> createState() => _SpaceReservedState();
}

class _SpaceReservedState extends ConsumerState<SpaceReserved> {
  bool _busy = false;

  Future<void> _cancel(String id) async {
    final reservation = widget.reservation;
    final confirmed = await showConfirmDialog(
      context,
      title: '예약을 취소할까요?',
      message: '${reservation.label}\n${reservation.time}\n함께 쓰는 사람의 예약도 취소돼요.',
      confirmLabel: '예약 취소하기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    // 답을 기다리는 사이에 화면을 닫아도 내 예약은 새로 받게 먼저 잡아 둔다
    final container = ProviderScope.containerOf(context);
    try {
      await ref.read(spaceRepositoryProvider).cancel(id);
      if (mounted) showNotice(context, '예약을 취소했어요');
      invalidateSpaces(container);
    } catch (error) {
      // 취소됐는지 모르거나 접속이 끊겼으면 다시 누르게 하지 않고 학교의 내역을 다시 읽는다
      final unconfirmed = isUnconfirmed(error), disconnected = isSchoolDisconnected(error);
      if (mounted && !disconnected) {
        showErrorNotice(context, unconfirmed ? '취소됐는지 확인하지 못했어요. 내 예약에 남아 있는지 봐 주세요.' : errorMessageOf(error));
      }
      if (unconfirmed || disconnected) {
        invalidateSpaces(container);
      } else if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservation = widget.reservation;
    final id = reservation.id;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Text('예약했어요', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand)),
          InfoRows([('장소', reservation.place), ('시간', reservation.time)]),
          MutedText('${reservation.gateTime}까지 모두 학술정보원 게이트를 지나 주세요. 그날 한 번이라도 출입했으면 돼요.'),
          if (reservation.cancelable && id != null)
            AppButton(label: _busy ? '취소하고 있어요' : '예약 취소하기', neutral: true, onPressed: _busy ? null : () => _cancel(id))
          else ...[
            const MutedText('이 예약은 학술정보원 홈페이지에서 취소할 수 있어요.'),
            const LibraryButton('학술정보원에서 취소하기'),
          ],
        ],
      ),
    );
  }
}

/// 학술정보원의 예약 화면을 연다.
class LibraryButton extends StatelessWidget {
  const LibraryButton(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      AppButton(label: label, neutral: true, onPressed: () => openOnWeb(context, libraryUrl));
}
