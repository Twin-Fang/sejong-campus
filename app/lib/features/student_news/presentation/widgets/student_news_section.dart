import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../home/presentation/widgets/home_section.dart';
import '../providers/student_news_data_providers.dart';
import 'news_cell.dart';

const _first = 6;

/// 홈의 포스터 줄. 보일 소식이 없거나 받지 못하면 구역도 두지 않는다.
class StudentNewsSection extends ConsumerWidget {
  const StudentNewsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(studentNewsListProvider).value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    return HomeSection(
      title: '학생 소식',
      linkLabel: '모두 보기',
      onLink: () => context.push('/notices?tab=student'),
      childPadding: EdgeInsets.zero,
      child: NewsRail(list.take(_first).toList()),
    );
  }
}
