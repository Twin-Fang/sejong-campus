import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../game/presentation/widgets/game_parts.dart';

const aiConnectPath = '/settings/ai';

// 웹(web/components/Icon.tsx)과 같은 선이다
const _linkPath =
    'M10 14a4 4 0 0 0 5.7 0l3-3A4 4 0 0 0 13 5.3l-1.2 1.2M14 10a4 4 0 0 0-5.7 0l-3 3A4 4 0 0 0 11 18.7l1.2-1.2';

/// 퀴즈 첫 화면과 비어 있는 새 퀴즈에서 AI 연결 안내로 가는 줄.
class MakeWithAiRow extends StatelessWidget {
  const MakeWithAiRow({super.key, this.side = AppSpace.s20});

  final double side;

  @override
  Widget build(BuildContext context) => GameRow(
    icon: _linkPath,
    label: 'AI로 문제 만들기',
    detail: '쓰던 AI에 강의 자료를 주고 초안을 받아요',
    detailLines: 2,
    side: side,
    onTap: () => context.push(aiConnectPath),
  );
}
