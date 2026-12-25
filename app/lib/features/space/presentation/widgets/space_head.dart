import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';

const spaceTitle = '공간 예약';

const classroomsPath = '/classrooms';
const studyPath = '/classrooms/study';
const loungePath = '/classrooms/lounge';
const readingRoomsPath = '/reading-rooms';

/// 강의실, 스터디룸, S-Lounge, 열람실을 오가는 탭. 화면은 저마다 주소가 있고, 옮겨도 뒤로 가기에 쌓이지 않는다.
class SpaceTabs extends StatelessWidget {
  const SpaceTabs(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
    child: AppLineTabs(
      options: const [
        (classroomsPath, '강의실'),
        (studyPath, '스터디룸'),
        (loungePath, 'S-Lounge'),
        (readingRoomsPath, '열람실'),
      ],
      selected: path,
      onSelect: (path) => context.replace(path),
    ),
  );
}

/// 예약하는 화면의 탭과 제목, 내 예약으로 가는 길.
class SpaceHead extends StatelessWidget {
  const SpaceHead(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpaceTabs(path),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
        child: Text(keepWords('언제 쓸 공간을 찾아요?'), style: Theme.of(context).textTheme.headlineMedium),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
        child: AppLinkButton(label: '내 예약 보기', onPressed: () => context.push('/classrooms/reservations')),
      ),
    ],
  );
}
