import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';

/// 첫 설정 단계의 제목 위에 놓는 움직이는 그림의 높이.
const stepArtHeight = 112.0;

/// 로그인과 첫 설정의 틀. 내용은 위에서 스크롤하고 버튼은 화면 아래에 둔다.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.children, required this.footer, this.header});

  final Widget? header;
  final List<Widget> children;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0), child: header),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.s20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: footer),
          ),
        ],
      ),
    );
  }
}

const _prevWidth = 96.0;

/// 첫 설정의 "이전"과 주 버튼 한 줄.
class PrevNextRow extends StatelessWidget {
  const PrevNextRow({super.key, required this.prev, required this.next});

  final Widget prev;
  final Widget next;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpace.s8,
      children: [
        SizedBox(width: _prevWidth, child: prev),
        Expanded(child: next),
      ],
    );
  }
}
