import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../domain/entities/home_data.dart';
import '../../domain/entities/home_layout.dart';
import '../providers/home_data_providers.dart';
import 'fit_list.dart';
import 'home_section.dart';
import 'interest_guide.dart';
import 'outside_list.dart';
import 'topic_lists.dart';

/// 내 소식: 학생이 고른 주제를 탭으로 본다.
class NewsSection extends ConsumerStatefulWidget {
  const NewsSection({super.key, required this.topics});

  final List<HomeTopic> topics;

  @override
  ConsumerState<NewsSection> createState() => _NewsSectionState();
}

class _NewsSectionState extends ConsumerState<NewsSection> {
  HomeTopic? _picked;

  @override
  Widget build(BuildContext context) {
    final topics = widget.topics;
    // 학교 밖 추천은 하루 첫 요청이 10초쯤 걸려서 탭을 고르기 전에 미리 받아 둔다
    if (topics.contains(HomeTopic.contest)) ref.watch(picksProvider(PickKind.contest));
    if (topics.contains(HomeTopic.activity)) ref.watch(picksProvider(PickKind.activity));
    // 보던 주제를 뺐으면 첫 주제로 간다
    final topic = topics.contains(_picked) ? _picked! : topics.first;
    return HomeSection(
      title: '내 소식',
      linkLabel: '바꾸기',
      onLink: () => context.push('/home/edit'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (topics.length > 1) ...[
            AppLineTabs<HomeTopic>(
              options: [for (final topic in topics) (topic, topic.label)],
              selected: topic,
              onSelect: (picked) => setState(() => _picked = picked),
            ),
            const SizedBox(height: AppSpace.s16),
          ],
          KeyedSubtree(
            key: ValueKey(topic),
            child: switch (topic) {
              HomeTopic.forYou => const FitList(),
              HomeTopic.contest => const OutsideList(kind: PickKind.contest),
              HomeTopic.activity => const OutsideList(kind: PickKind.activity),
              HomeTopic.freshman => const FreshmanList(),
              HomeTopic.labs => const LabRecruitList(),
              _ => TopicNoticeList(topic: topic),
            },
          ),
          if (topic == HomeTopic.forYou ||
              topic == HomeTopic.open ||
              topic == HomeTopic.department ||
              topic.category != null)
            Center(
              child: AppLinkButton(
                label: '공지 모두 보기',
                arrow: true,
                onPressed: () => context.push('/notices', extra: topic.category),
              ),
            ),
          // 공지가 첫 화면에서 밀려나지 않게 고르기는 목록 아래에 둔다
          const InterestGuide(),
        ],
      ),
    );
  }
}
