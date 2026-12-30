import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/study_timer.dart';
import '../study_timer_labels.dart';

/// 순위의 한 줄: 순위, 캐릭터([face]), 이름과 설명([about]), 시간. 내 줄은 크림슨이다. 상자나 배지는 두지 않는다.
class StudyRankRow extends StatelessWidget {
  const StudyRankRow({
    super.key,
    required this.rank,
    required this.name,
    required this.seconds,
    required this.isMine,
    this.face,
    this.about,
  });

  /// 학생 한 줄. [showsAbout]이면 학과와 학번도 적는다.
  StudyRankRow.student(StudyRankEntry entry, {super.key, bool showsAbout = false})
    : rank = entry.rank,
      name = entry.name,
      seconds = entry.seconds,
      isMine = entry.isMine,
      face = entry.face,
      about = showsAbout ? studentLines(entry).join(' · ') : null;

  final int rank;
  final String name;
  final int seconds;
  final bool isMine;
  final ProfileFace? face;
  final String? about;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final mine = isMine ? TextStyle(color: colors.fgBrand, fontWeight: AppFont.extraBold) : null;
    // 글자를 크게 쓰면 시간이 이름을 밀어내지 않게 아래로 내린다
    final isBelow = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final time = Text(
      studyTime(seconds),
      style: textTheme.bodyMedium
          ?.copyWith(fontSize: AppFont.s15, fontFeatures: const [FontFeature.tabularFigures()])
          .merge(mine),
    );
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: about == null ? 56 : 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 24),
                child: Text(
                  '$rank',
                  semanticsLabel: '$rank위',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.merge(mine),
                ),
              ),
              if (face case final face?) AvatarImage(face, size: AppSize.avatarHeader, hasBorder: false),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(keepWords(name), style: textTheme.bodyLarge?.merge(mine)),
                    if (about case final about? when about.isNotEmpty)
                      Text(keepWords(about), style: textTheme.bodyMedium),
                    if (isBelow) time,
                  ],
                ),
              ),
              if (!isBelow) time,
            ],
          ),
        ),
      ),
    );
  }
}

/// 옆 여백을 두고 가는 선으로 나눈 줄들.
class StudyRankRows extends StatelessWidget {
  const StudyRankRows(this.rows, {super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) ...[if (index > 0) const Divider(), row],
      ],
    ),
  );
}

/// 학과와 "23학번". 모르면 뺀다.
List<String> studentLines(StudyRankEntry entry) => [
  ?entry.major,
  if (entry.admissionYear.isNotEmpty) '${entry.admissionYear}학번',
];

/// 가운데가 나인 캐릭터 셋.
class StudyTrio extends StatelessWidget {
  const StudyTrio({super.key, required this.mine, this.size = 72, this.mySize = AppSize.avatarLarge});

  final ProfileFace mine;
  final double size;
  final double mySize;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpace.s12,
    children: [
      AvatarImage(const (character: Avatar.e, photo: null), size: size, hasBorder: false),
      AvatarImage(mine, size: mySize, hasBorder: false),
      AvatarImage(const (character: Avatar.o, photo: null), size: size, hasBorder: false),
    ],
  );
}

/// 참여한 친구가 적을 때 친구를 찾으러 가는 안내.
class StudyFindFriends extends StatelessWidget {
  const StudyFindFriends({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s32, AppSpace.s20, AppSpace.s32, AppSpace.s20),
    child: Column(
      spacing: AppSpace.s4,
      children: [
        Text(
          keepWords('친구가 참여하면 함께 견줄 수 있어요'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        AppLinkButton(label: '친구 찾기', arrow: true, onPressed: () => context.push('/friends/find')),
      ],
    ),
  );
}
