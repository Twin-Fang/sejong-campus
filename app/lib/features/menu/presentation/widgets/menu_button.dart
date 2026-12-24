import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';

const _menuPath = 'M5 7h14M5 12h14M5 17h14';

/// 하단 탭 화면의 머리줄 오른쪽 끝에 두는 전체 메뉴 단추.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpace.s8),
    child: IconButton(tooltip: '전체 메뉴', onPressed: () => context.push('/menu'), icon: const LineIcon(_menuPath)),
  );
}
