import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/widgets/category_icon.dart';

/// 첫 소개와 로그인 전 화면에서 보여 주는 예시. 진짜 자료가 아니다.
class NoticePreview extends StatelessWidget {
  const NoticePreview({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Rows([('국가장학금 2차 신청', '3일 남았어요'), ('교내 해커톤 참가자 모집', '5일 남았어요'), ('겨울방학 어학 특강', '일주일 남았어요')]);
}

class MePreview extends StatelessWidget {
  const MePreview({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Rows([('지금 지원할 수 있는 공지', '4건'), ('다음 수업', '오후 1:30'), ('졸업까지 남은 학점', '27학점')]);
}

class AlarmPreview extends StatelessWidget {
  const AlarmPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Appear(
      child: _Card(
        child: Row(
          spacing: AppSpace.s12,
          children: [
            const AppSvg('assets/logo.svg', height: AppSpace.s40),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('내일 마감이에요', style: textTheme.bodyLarge),
                  Text('저장한 국가장학금 2차 신청', style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AskPreview extends StatelessWidget {
  const AskPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s16,
      children: [
        Appear(
          child: Align(
            alignment: Alignment.centerRight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgNeutralWeak,
                borderRadius: BorderRadius.circular(AppRadius.bubble),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                child: Text('이번 주에 마감하는 장학금 알려줘', style: textTheme.bodyLarge),
              ),
            ),
          ),
        ),
        Appear(order: 5, child: Text(keepWords('국가장학금 2차 신청이 금요일 오후 6시에 마감돼요.'), style: textTheme.bodyLarge)),
        Appear(
          order: 9,
          child: _Card(
            child: Row(
              spacing: AppSpace.s12,
              children: [
                LineIcon(NoticeCategory.scholarship.iconPath),
                Expanded(child: Text('출처: 국가장학금 2차 신청 안내', style: textTheme.bodyMedium)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 나를 가운데 두고 관심 분야가 둘러선 그림.
class KnowledgePreview extends StatelessWidget {
  const KnowledgePreview({super.key});

  static const _hubs = [
    NoticeCategory.scholarship,
    NoticeCategory.research,
    NoticeCategory.startup,
    NoticeCategory.academic,
    NoticeCategory.club,
  ];
  static const _height = 240.0;
  static const _hubWidth = 88.0;
  static const _hubHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, box) {
          final centre = Offset(box.maxWidth / 2, _height / 2);
          final spots = [
            for (var i = 0; i < _hubs.length; i++)
              centre +
                  Offset.fromDirection(
                    -math.pi / 2 + i * 2 * math.pi / _hubs.length,
                    1,
                  ).scale(math.min(box.maxWidth / 2 - _hubWidth / 2, 128), (_height - _hubHeight) / 2),
          ];
          return Stack(
            children: [
              Positioned.fill(
                child: Appear(child: CustomPaint(painter: _SpokePainter(centre, spots, colors.strokeWeak))),
              ),
              Positioned(
                left: centre.dx - AppSpace.s28,
                top: centre.dy - AppSpace.s28,
                child: CircleAvatar(
                  radius: AppSpace.s28,
                  backgroundColor: colors.fgNeutral,
                  child: Text('나', style: textTheme.titleLarge?.copyWith(color: colors.bgDefault)),
                ),
              ),
              for (final (index, hub) in _hubs.indexed)
                Positioned(
                  left: spots[index].dx - _hubWidth / 2,
                  top: spots[index].dy - _hubHeight / 2,
                  width: _hubWidth,
                  height: _hubHeight,
                  child: Appear(
                    order: index + 2,
                    child: ColoredBox(
                      color: colors.bgDefault,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          LineIcon(hub.iconPath, color: colors.fgBrand),
                          Text(
                            hub.label,
                            maxLines: 1,
                            textScaler: TextScaler.noScaling,
                            style: textTheme.labelSmall?.copyWith(color: colors.fgNeutral, fontWeight: AppFont.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SpokePainter extends CustomPainter {
  const _SpokePainter(this.centre, this.spots, this.color);

  final Offset centre;
  final List<Offset> spots;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (final spot in spots) {
      canvas.drawLine(centre, spot, line);
    }
  }

  @override
  bool shouldRepaint(_SpokePainter old) => old.color != color || old.centre != centre;
}

class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      spacing: AppSpace.s10,
      children: [
        for (final (index, (label, value)) in rows.indexed)
          Appear(
            order: index * 2,
            child: _Card(
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Expanded(child: Text(label, style: textTheme.bodyLarge)),
                  Text(value, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.bgFloating,
      border: Border.all(color: context.colors.strokeWeak),
      borderRadius: BorderRadius.circular(AppRadius.r4),
    ),
    child: Padding(padding: const EdgeInsets.all(AppSpace.s16), child: child),
  );
}
