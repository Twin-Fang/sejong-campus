import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';

/// 부르는 화면의 몸통: 사람 고르기, QR, 초대 링크 복사하기. 팀 채팅방과 약속이 함께 쓴다.
class InviteBoard extends StatelessWidget {
  const InviteBoard({
    super.key,
    required this.peopleLabel,
    required this.onPeople,
    required this.path,
    required this.qrLabel,
    this.actions = const [],
  });

  final String peopleLabel;
  final VoidCallback onPeople;

  /// 초대 링크에서 웹 주소 뒤에 붙는 것. 받는 중이면 null이다.
  final String? path;
  final String qrLabel;

  /// 링크 복사하기 아래에 놓는 버튼.
  final List<Widget> actions;

  Future<void> _copy(BuildContext context, String path) async {
    await Clipboard.setData(ClipboardData(text: webUrl(path)));
    if (context.mounted) showNotice(context, '초대 링크를 복사했어요');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final path = this.path;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        AppRow(
          icon: 'assets/icons/person.svg',
          label: keepWords(peopleLabel),
          description: '고르면 바로 들어와요',
          onTap: onPeople,
        ),
        const SizedBox(height: AppSpace.s8),
        const SectionGap(),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s28, AppSpace.s20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s16,
            children: [
              Text(keepWords('QR이나 링크로 들어오기'), textAlign: TextAlign.center, style: textTheme.titleLarge),
              Center(
                child: path == null ? const Skeleton(width: 220, height: 220) : QrCode(webUrl(path), label: qrLabel),
              ),
              Text(keepWords('이 링크를 가진 세종대 학생이 들어올 수 있어요.'), textAlign: TextAlign.center, style: textTheme.bodyMedium),
              AppButton(label: '초대 링크 복사하기', onPressed: path == null ? null : () => _copy(context, path)),
              ...actions,
            ],
          ),
        ),
      ],
    );
  }
}
