import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../domain/entities/app_feature.dart';
import '../open_feature.dart';

const _columns = 3;
// 여섯 개만 먼저 보이고 나머지는 "더 보기"로 편다
const _first = 6;

/// 홈의 바로가기. 아이콘 아래에 이름을 적는다.
class ShortcutSection extends StatefulWidget {
  const ShortcutSection({super.key});

  @override
  State<ShortcutSection> createState() => _ShortcutSectionState();
}

class _ShortcutSectionState extends State<ShortcutSection> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final shown = _showAll ? homeShortcuts : homeShortcuts.sublist(0, _first);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s12, 0, AppSpace.s12, AppSpace.s24),
      child: Column(
        children: [
          for (var start = 0; start < shown.length; start += _columns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 마지막 줄이 모자라면 빈 칸으로 채워 윗줄과 자리를 맞춘다
                for (var i = start; i < start + _columns; i++)
                  Expanded(child: i < shown.length ? _Shortcut(shown[i]) : const SizedBox.shrink()),
              ],
            ),
          if (!_showAll) AppLinkButton(label: '더 보기', onPressed: () => setState(() => _showAll = true)),
        ],
      ),
    );
  }
}

class _Shortcut extends ConsumerWidget {
  const _Shortcut(this.feature);

  final AppFeature feature;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      // 표시는 없애도 화면을 읽어 주는 기능에는 브라우저로 나간다고 알린다
      hint: feature.kind == FeatureKind.web ? '웹에서 열려요' : null,
      child: InkWell(
        onTap: () => openFeature(context, ref, feature),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s12),
          child: Column(
            spacing: AppSpace.s8,
            children: [
              AppSvg(feature.icon, height: 28),
              Text(
                keepWords(feature.label),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.colors.fgNeutral, fontWeight: AppFont.semibold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
