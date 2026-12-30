import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../router/locations.dart';
import 'previews.dart';

/// 로그인해야 쓰는 탭과 화면이 무엇을 해 주는지. 로그인 전이나 로그인이 풀렸을 때 그 자리에 보인다.
enum GuestTab {
  knowledge('저장한 공지를 한눈에 이어 봐요', '분야와 마감, 낼 서류까지 모아서 보여 드려요.', KnowledgePreview()),
  me('지원할 수 있는 공지를 골라 드려요', '평점이나 어학 점수를 넣으면 조건에 맞는지 알려 드려요.', MePreview()),
  saved('로그인하면 저장한 공지를 볼 수 있어요', '저장한 공지는 그대로 남아 있어요.'),
  notifications('로그인하면 받은 알림을 볼 수 있어요', '알려 드린 마감과 새 공지를 30일 동안 모아 둬요.'),
  notificationSettings('로그인하면 받을 알림을 고를 수 있어요', '마감과 새 공지 가운데 필요한 것만 알려 드려요.'),
  classrooms('로그인하면 공간을 예약할 수 있어요', '빈 강의실을 찾고 내 예약도 볼 수 있어요. 스터디룸과 S-Lounge의 빈 시간은 로그인하지 않아도 볼 수 있어요.'),
  classics('로그인하면 고전독서 시험을 예약할 수 있어요', '부족한 영역을 보고 책과 시간을 골라요.'),
  cafeteria('로그인하면 교내 식당 메뉴를 볼 수 있어요', '식당마다 파는 메뉴와 가격을 알려 드려요.'),
  community('로그인하면 커뮤니티를 쓸 수 있어요', '세종대 학생끼리 묻고 이야기해요.'),
  market('로그인하면 장터를 쓸 수 있어요', '물건을 사고팔고, 같이 살 학생을 찾아요.'),
  gather('로그인하면 같이 할 사람을 찾을 수 있어요', '밥, 택시, 팀플을 같이할 학생을 모아요.'),
  chat('로그인하면 채팅을 볼 수 있어요', '다른 학생과 나눈 이야기를 이어서 해요.'),
  courses('로그인하면 내 과목을 볼 수 있어요', '집현캠퍼스의 과제와 영상 마감, 새 공지를 모아 드려요.'),
  emoticons('로그인하면 이모티콘을 받을 수 있어요', '받은 이모티콘을 채팅에서 보내요.'),
  friends('로그인하면 친구를 추가할 수 있어요', '연락처를 몰라도 친구와 이야기할 수 있어요.'),
  meets('로그인하면 약속 시간을 정할 수 있어요', '되는 시간을 각자 칠하면 모두 만날 수 있는 때를 찾아 드려요.'),
  games('로그인하면 같이 할 방을 만들 수 있어요', '친구를 부르면 모두의 화면에 같은 결과가 함께 보여요.'),
  quizzes('로그인하면 퀴즈를 만들고 풀 수 있어요', '문제를 만들어 방을 열면 다 함께 한 문제씩 풀어요.'),
  studyTimer('로그인하면 공부한 시간을 잴 수 있어요', '친구, 학과와 순위를 견주고 지난 기록도 다시 봐요.'),
  aiConnect('로그인하면 AI를 연결할 수 있어요', '쓰던 AI에게 말하면 세종캠퍼스에 바로 넣어 줘요.'),
  events('로그인하면 행사를 신청할 수 있어요', '선착순과 추첨 행사를 신청하고 결과를 바로 봐요.'),
  promotions('로그인하면 이벤트에 참여할 수 있어요', '추첨과 선착순 경품, 크레딧을 받고 결과를 봐요.'),
  nearby('로그인하면 학교 주변 가게를 볼 수 있어요', '학생이 추천한 맛집과 제휴 매장을 알려 드려요.'),
  todos('로그인하면 할 일을 적을 수 있어요', '날짜마다 할 일을 적고 하나씩 체크해요.'),
  timetable('로그인하면 시간표를 짤 수 있어요', '강의를 골라 담고 여러 시간표를 저장해 둬요.'),
  registration('로그인하면 수강신청을 연습할 수 있어요', '실제와 같은 순서로 미리 해 봐요.'),
  reviews('로그인하면 강의평을 볼 수 있어요', '먼저 들은 학생의 평가를 보고 골라요.'),
  exams('로그인하면 족보를 볼 수 있어요', '선배가 올린 시험 자료를 보고 내 자료도 올려요.'),
  clubs('로그인하면 내 동아리를 볼 수 있어요', '동아리를 저장하면 모집 시작과 마감을 알려 드려요.'),
  showcases('로그인하면 내 앱을 올릴 수 있어요', '내가 만든 앱과 사이트를 학생들에게 알려요.'),
  studentNews('로그인하면 학생 소식을 볼 수 있어요', '학생과 동아리, 학생회가 여는 공연, 전시, 대회를 알려 드려요.'),
  inquiries('로그인하면 문의할 수 있어요', '보낸 문의와 답변도 다시 볼 수 있어요.');

  const GuestTab(this.title, this.message, [this.preview]);

  final String title;
  final String message;

  /// 예시 화면. 없으면 글만 보인다.
  final Widget? preview;
}

/// 쓰는 중에 로그인이 풀렸으면 바로 로그인을 연다. 마치면 보던 화면으로 돌아온다.
class GuestView extends ConsumerStatefulWidget {
  const GuestView(this.tab, {super.key});

  final GuestTab tab;

  @override
  ConsumerState<GuestView> createState() => _GuestViewState();
}

class _GuestViewState extends ConsumerState<GuestView> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 다른 화면에 가려져 있으면 보일 때 연다
    if (!TickerMode.valuesOf(context).enabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(sessionStoreProvider).takeExpired()) context.push(loginLocation());
    });
  }

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Text(keepWords(tab.title), style: textTheme.headlineMedium),
              const SizedBox(height: AppSpace.s8),
              Text(keepWords(tab.message), style: textTheme.bodyMedium),
              if (tab.preview case final preview?) ...[
                const SizedBox(height: AppSpace.s32),
                Semantics(label: '예시 화면', container: true, child: preview),
                const SizedBox(height: AppSpace.s12),
                Text('예시로 만든 화면이에요', textAlign: TextAlign.center, style: textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        Padding(
          // 하단 탭에서는 떠 있는 메뉴 위에 놓는다
          padding: EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s8,
            AppSpace.s20,
            AppSpace.s20 + MediaQuery.paddingOf(context).bottom,
          ),
          child: AppButton(label: '로그인하고 시작하기', onPressed: () => context.push(loginLocation())),
        ),
      ],
    );
  }
}
