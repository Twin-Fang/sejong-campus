import 'package:flutter/material.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

import '../theme/app_colors.dart';

const _size = 220.0;

/// 다른 휴대폰이 찍을 QR. 배경과의 차이가 커야 잘 읽혀 언제나 흰 바탕에 검게 그린다.
class QrCode extends StatelessWidget {
  const QrCode(this.data, {super.key, required this.label});

  final String data;

  /// 화면 낭독기가 읽는 이름.
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: Container(
      width: _size,
      height: _size,
      color: AppColors.onSolid,
      child: PrettyQrView.data(
        data: data,
        decoration: PrettyQrDecoration(shape: PrettyQrSquaresSymbol(color: context.colors.fgNeutral)),
      ),
    ),
  );
}
