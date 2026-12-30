import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/links/print_document.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../classroom_providers.dart';
import '../../domain/entities/classroom.dart';
import '../providers/classroom_data_providers.dart';

/// 예약으로 채운 사용허가서를 인쇄하거나 공유한다. 학교가 예약을 확인하기 전에는 언제 되는지만 알린다.
class PermitActions extends ConsumerStatefulWidget {
  const PermitActions(this.reservation, {super.key});

  final Reservation reservation;

  @override
  ConsumerState<PermitActions> createState() => _PermitActionsState();
}

class _PermitActionsState extends ConsumerState<PermitActions> {
  bool _busy = false;

  Future<void> _run(Future<void> Function(String name, Uint8List pdf) open) async {
    final number = widget.reservation.number;
    setState(() => _busy = true);
    try {
      await open('사용허가서_$number.pdf', await ref.read(classroomRepositoryProvider).getPermit(number));
    } on AppException catch (error) {
      if (!mounted) return;
      if (isSchoolDisconnected(error)) return ref.invalidate(reservationsProvider);
      showErrorNotice(context, error.message);
    } on PlatformException {
      if (mounted) showErrorNotice(context, '사용허가서를 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.reservation.confirmed) return const MutedText('학교가 예약을 확인하면 출력할 수 있어요.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        AppButton(label: '인쇄하기', onPressed: _busy ? null : () => _run(printPdf)),
        AppButton(label: 'PDF 공유하기', neutral: true, onPressed: _busy ? null : () => _run(sharePdf)),
      ],
    );
  }
}
