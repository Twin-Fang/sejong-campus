import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/club_event_form.dart';
import '../event_form_labels.dart';
import 'club_parts.dart';

/// 옅은 바탕의 상자.
class _Box extends StatelessWidget {
  const _Box({required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: AppSpace.s6),
    padding: const EdgeInsets.all(AppSpace.s16),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.r4)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );
}

/// 보낼 참가비와 계좌.
class FeeCard extends StatelessWidget {
  const FeeCard(this.fee, {super.key});

  final ClubEventFee fee;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: fee.accountNumber));
    if (context.mounted) showNotice(context, '계좌번호를 복사했어요');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Box(
      color: context.colors.bgNeutralWeak,
      children: [
        Text(keepWords('${whenText(fee.until)}까지 보내 주세요'), style: textTheme.bodyMedium),
        Text(wonText(fee.amount), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s6),
        Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(keepWords('${fee.bank} · ${fee.accountHolder}'), style: textTheme.bodyMedium),
                  Text(fee.accountNumber, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: '계좌번호 복사하기',
              excludeSemantics: true,
              onTap: () => _copy(context),
              child: AppButton(label: '복사하기', compact: true, onPressed: () => _copy(context)),
            ),
          ],
        ),
      ],
    );
  }
}

/// 내 참가비의 상태.
class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.payment, required this.fee});

  final ClubPayment payment;
  final ClubEventFee fee;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final (:title, :about) = myPaymentText(payment, fee);
    final (background, foreground) = switch (payment.status) {
      ClubPaymentStatus.paid => (colors.bgPositiveWeak, colors.fgPositive),
      ClubPaymentStatus.again => (colors.bgBrandWeak, colors.fgBrand),
      _ => (colors.bgNeutralWeak, colors.fgNeutral),
    };
    return Semantics(
      liveRegion: true,
      child: _Box(
        color: background,
        children: [
          Text(keepWords(title), style: textTheme.titleLarge?.copyWith(color: foreground)),
          if (about.isNotEmpty) Text(keepWords(about), style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// 캡처를 누가 보고 언제까지 보관하는지. 캡처를 받지 않으면 참가비 기록만 알린다.
class FeeNotice extends StatelessWidget {
  const FeeNotice({super.key, required this.clubName, required this.receipt});

  final String clubName;
  final bool receipt;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (receipt) ...[
        ClubNote('· $clubName 운영진이 보고, 다른 부원에게는 보이지 않아요.'),
        const ClubNote('· 회계에 쓰려고 행사가 끝나도 보관해요.'),
        const ClubNote('· 탈퇴하면 캡처는 지우고 이름, 금액, 냈는지는 남겨요.'),
        const ClubNote('남은 돈이 보이면 가리고 올려도 돼요.'),
      ] else
        const ClubNote('탈퇴해도 회계에 쓰려고 이름, 금액, 냈는지는 남겨요.'),
    ],
  );
}

/// 신청한 사람의 참가비 상태. 확인할 것은 대표색이고 낸 것은 초록이다.
class PaymentLabel extends StatelessWidget {
  const PaymentLabel(this.status, {super.key, this.style});

  final ClubPaymentStatus status;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Text(
      status.label,
      style: (style ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(
        fontWeight: AppFont.bold,
        color: switch (status) {
          ClubPaymentStatus.waiting => colors.fgBrand,
          ClubPaymentStatus.paid => colors.fgPositive,
          _ => colors.fgNeutral,
        },
      ),
    );
  }
}
