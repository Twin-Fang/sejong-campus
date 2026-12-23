import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../router/locations.dart';
import 'previews.dart';

/// 로그인해야 쓰는 탭이 무엇을 해 주는지. 로그인 전에 그 탭 자리에 보인다.
enum GuestTab {
  search('공지를 하나씩 찾지 않아도 돼요', '궁금한 걸 물어보면 근거가 된 공지와 함께 답해 드려요.', AskPreview()),
  knowledge('저장한 공지를 한눈에 이어 봐요', '분야와 마감, 낼 서류까지 모아서 보여 드려요.', KnowledgePreview()),
  saved('마감이 가까운 공지부터 보여 드려요', '공지에서 책갈피를 누르면 여기에 모여요.', NoticePreview()),
  me('지원할 수 있는 공지를 골라 드려요', '평점이나 어학 점수를 넣으면 조건에 맞는지 알려 드려요.', MePreview());

  const GuestTab(this.title, this.message, this.preview);

  final String title;
  final String message;
  final Widget preview;
}

class GuestView extends StatelessWidget {
  const GuestView(this.tab, {super.key});

  final GuestTab tab;

  @override
  Widget build(BuildContext context) {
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
              const SizedBox(height: AppSpace.s32),
              Semantics(label: '예시 화면', container: true, child: tab.preview),
              const SizedBox(height: AppSpace.s12),
              Text('예시로 만든 화면이에요', textAlign: TextAlign.center, style: textTheme.bodyMedium),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: '로그인하고 시작하기', onPressed: () => context.push(loginLocation())),
        ),
      ],
    );
  }
}
