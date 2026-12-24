import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import 'line_icon.dart';

const _penPath = 'M5 19l1-4L16.5 4.5l3 3L9 18Z';

/// 버튼이 목록의 끝을 가리지 않게 비워 두는 높이.
const writeButtonSpace = 96.0;

/// 목록([body]) 위에 쓰기 버튼이 떠 있는 화면. 하단 탭에서는 버튼이 유리 메뉴 위로 올라온다.
class WriteScaffold extends StatelessWidget {
  const WriteScaffold({super.key, required this.label, required this.onWrite, required this.body});

  final String label;

  /// 쓸 수 없는 곳이면 null이고 버튼도 없다.
  final VoidCallback? onWrite;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    // Scaffold는 버튼에게 메뉴의 높이를 알려 주지 않는다. 기기의 아래 여백은 Scaffold가 이미 비운다
    final menu = MediaQuery.paddingOf(context).bottom - MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      floatingActionButton: onWrite == null
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: menu.clamp(0, double.infinity)),
              child: FloatingActionButton.extended(
                heroTag: null,
                onPressed: onWrite,
                backgroundColor: context.colors.fgBrand,
                foregroundColor: AppColors.onSolid,
                shape: const StadiumBorder(),
                icon: const LineIcon(_penPath, size: 20, color: AppColors.onSolid),
                label: Text(
                  label,
                  style: const TextStyle(fontSize: AppFont.s16, fontWeight: AppFont.bold),
                ),
              ),
            ),
      body: body,
    );
  }
}
