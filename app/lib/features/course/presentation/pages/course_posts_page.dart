import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../course_providers.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';
import '../widgets/post_rows.dart';
import 'course_page.dart';

/// 한 과목의 공지나 자료 모두.
class CoursePostsPage extends ConsumerWidget {
  const CoursePostsPage({super.key, required this.courseId, required this.kind});

  final int courseId;
  final CoursePostKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = coursePostsProvider((courseId: courseId, kind: kind));
    final async = ref.watch(provider);
    final page = currentOf(async);
    final container = ProviderScope.containerOf(context);
    return BackScaffold(
      title: kind.label,
      subtitle: currentOf(ref.watch(courseDetailProvider(courseId)))?.course.name,
      actions: [
        if (page?.posts.any((post) => post.unread) ?? false)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s20),
            child: AppLinkButton(
              label: '모두 읽기',
              onPressed: () => attempt(context, () async {
                await ref.read(courseRepositoryProvider).readPosts(courseId, kind);
                refreshNewPosts(container);
              }),
            ),
          ),
      ],
      body: page == null
          ? async.hasError && !async.isLoading
                ? CourseError(async.error!, onRetry: () => ref.invalidate(provider))
                : const SkeletonList()
          : page.posts.isEmpty
          ? MessageView(message: '새 ${kind.label}가 올라오면 여기에 보여요.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s32),
              children: [
                PostRows(page.posts),
                if (page.posts.length < page.total)
                  LoadMoreButton(label: '더 보기', onLoad: ref.read(provider.notifier).loadMore),
              ],
            ),
    );
  }
}
