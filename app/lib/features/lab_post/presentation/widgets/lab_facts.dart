import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../campus_guide/presentation/widgets/fact_row.dart';
import '../../domain/entities/lab_post.dart';
import '../lab_post_labels.dart';
import '../providers/lab_post_data_providers.dart';

/// 연구실 모집 글의 상태와 연구실, 모집 정보. 글 상세의 본문 위에 놓는다.
class LabFacts extends ConsumerWidget {
  const LabFacts({super.key, required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = labPostProvider(postId);
    final async = ref.watch(provider);
    final detail = async.value;
    if (detail == null) {
      return async.hasError && !async.isLoading
          ? SectionFailed('연구실 정보를 불러오지 못했어요. ${errorMessageOf(async.error!)}', onRetry: () => ref.invalidate(provider))
          : const SkeletonFacts();
    }
    final post = detail.post;
    final style = Theme.of(context).textTheme.bodyLarge;
    Widget value(String text) => Text(keepWords(text), style: style);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StateLabel(post.stateText, active: post.state == RecruitState.open),
        const SizedBox(height: AppSpace.s8),
        FactRow('연구실', value('${post.professorName} 교수 연구실')),
        FactRow('학과', value(post.departments.join(', '))),
        if (post.researchField.isNotEmpty) FactRow('연구분야', value(post.researchField)),
        if (post.type == LabPostType.recruit) ...[
          FactRow('모집 대상', value(post.targetText)),
          FactRow('모집 기간', value(post.periodText)),
          FactRow('지원 방법', value(detail.applyMethod)),
        ],
        if (post.professorId case final id?)
          AppLinkButton(label: '연구실 보기', arrow: true, onPressed: () => context.push('/graduate/labs/$id')),
      ],
    );
  }
}
