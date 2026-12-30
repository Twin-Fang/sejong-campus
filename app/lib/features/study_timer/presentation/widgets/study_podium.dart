import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/study_timer.dart';
import '../study_timer_labels.dart';
import 'study_rank_parts.dart';

const _columnMost = 132.0;
const _firstFace = 104.0;
const _otherFace = 68.0;
const _firstRank = 28.0;
const _otherRank = 20.0;

/// 1~3위의 캐릭터를 나란히 보인다. 셋이면 1위가 가운데이고, 둘이면 1위부터다.
class StudyPodium extends StatelessWidget {
  const StudyPodium(this.entries, {super.key, required this.showsAbout});

  final List<StudyRankEntry> entries;
  final bool showsAbout;

  @override
  Widget build(BuildContext context) {
    final shown = entries.length > 2 ? [entries[1], entries[0], entries[2]] : entries;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s20, AppSpace.s12, AppSpace.s20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gaps = AppSpace.s8 * (shown.length - 1);
          final width = math.min(_columnMost, (constraints.maxWidth - gaps) / shown.length);
          // 이름이 두 줄이 되어도 캐릭터의 아래가 맞게 캐릭터와 글을 따로 줄 세운다
          return Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.s8,
                children: [
                  for (final it in shown)
                    SizedBox(
                      width: width,
                      child: Center(
                        heightFactor: 1,
                        child: AvatarImage(
                          it.face,
                          size: math.min(width, it.rank == 1 ? _firstFace : _otherFace),
                          hasBorder: false,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s8,
                children: [
                  for (final it in shown)
                    // 화면 낭독기는 보이는 차례가 아니라 순위대로 읽는다
                    Semantics(
                      container: true,
                      sortKey: OrdinalSortKey(entries.indexOf(it).toDouble()),
                      child: SizedBox(
                        width: width,
                        child: _Words(it, showsAbout: showsAbout),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.entry, {required this.showsAbout});

  final StudyRankEntry entry;
  final bool showsAbout;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final color = entry.isMine ? colors.fgBrand : colors.fgNeutral;
    // 셋이 나란해 칸이 좁다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: MergeSemantics(
        child: Column(
          children: [
            Text(
              '${entry.rank}',
              semanticsLabel: '${entry.rank}위',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: entry.rank == 1 ? _firstRank : _otherRank,
                // 순위의 크기가 달라도 이름이 같은 높이에서 시작한다
                height: _firstRank * 1.2 / (entry.rank == 1 ? _firstRank : _otherRank),
                fontWeight: AppFont.extraBold,
                color: color,
              ),
            ),
            Text(
              entry.name,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold, color: color),
            ),
            if (showsAbout)
              for (final line in studentLines(entry))
                Text(
                  line,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s13, height: 1.4),
                ),
            const SizedBox(height: AppSpace.s2),
            Text(
              studyTime(entry.seconds),
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: AppFont.semibold,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
