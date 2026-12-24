import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'fit_list.dart';
import 'home_section.dart';
import 'interest_guide.dart';
import 'outside_list.dart';

/// 나에게 맞는 소식: 공지, 공모전, 대외활동을 탭 하나로 본다.
class NewsSection extends ConsumerStatefulWidget {
  const NewsSection({super.key});

  @override
  ConsumerState<NewsSection> createState() => _NewsSectionState();
}

class _NewsSectionState extends ConsumerState<NewsSection> {
  /// null이면 학교 공지다.
  PickKind? _kind;

  @override
  Widget build(BuildContext context) {
    // 학교 밖 추천은 하루 첫 요청이 10초쯤 걸려서 탭을 고르기 전에 미리 받아 둔다
    for (final kind in PickKind.values) {
      ref.watch(picksProvider(kind));
    }
    final kind = _kind;
    return HomeSection(
      title: '나에게 맞는 소식',
      linkLabel: '공지 모두 보기',
      onLink: () => context.push('/notices'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InterestGuide(),
          AppLineTabs<PickKind?>(
            options: [(null, '공지'), for (final kind in PickKind.values) (kind, kind.label)],
            selected: kind,
            onSelect: (picked) => setState(() => _kind = picked),
          ),
          const SizedBox(height: AppSpace.s16),
          if (kind == null) const FitList() else OutsideList(key: ValueKey(kind), kind: kind),
        ],
      ),
    );
  }
}
