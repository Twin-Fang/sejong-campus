import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../auth_providers.dart';
import '../../domain/entities/report_reason.dart';

/// 다른 학생의 공개 프로필을 신고한다. 이유를 고르면 바로 보낸다.
class ProfileReport extends ConsumerStatefulWidget {
  const ProfileReport({super.key, required this.memberId});

  final String memberId;

  @override
  ConsumerState<ProfileReport> createState() => _ProfileReportState();
}

class _ProfileReportState extends ConsumerState<ProfileReport> {
  bool _busy = false;

  Future<void> _report() async {
    final reason = await showAppBottomSheet<ReportReason>(context, builder: _sheet);
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    String message;
    var kind = NoticeKind.done;
    try {
      await ref.read(authRepositoryProvider).reportProfile(widget.memberId, reason);
      message = '신고했어요. 관리자가 확인할게요.';
    } catch (error) {
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showNotice(context, message, kind: kind);
  }

  Widget _sheet(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                Semantics(header: true, child: Text('왜 신고해요?', style: textTheme.titleLarge)),
                Text(keepWords('누가 신고했는지는 다른 학생에게 알리지 않아요.'), style: textTheme.bodyMedium),
              ],
            ),
          ),
          for (final reason in ReportReason.values)
            InkWell(
              onTap: () => Navigator.of(context).pop(reason),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
                child: Text(reason.label, style: textTheme.bodyLarge),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Center(
    child: AppLinkButton(label: '프로필 신고하기', onPressed: _busy ? null : _report),
  );
}
