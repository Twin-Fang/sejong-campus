import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../../community/presentation/widgets/attachments.dart' show clipPath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';
import 'course_page.dart';

/// 과목의 글 하나. 내용은 서버가 저장하지 않고 열 때마다 학교에서 받는다. 알림을 누르면 여는 화면이다.
class CoursePostPage extends ConsumerWidget {
  const CoursePostPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = coursePostProvider(id);
    // 다 보인 글만 읽은 것으로 한다. 알리지 못하면 새 글 표시가 남을 뿐이다
    ref.listen(provider, (_, next) {
      if (next.value case final detail? when !next.isLoading) {
        readCoursePost(ProviderScope.containerOf(context), detail.post).ignore();
      }
    });
    final async = ref.watch(provider);
    final detail = currentOf(async);
    void retry() => ref.invalidate(provider);
    return BackScaffold(
      title: detail?.courseName ?? '과목 글',
      body: detail != null
          ? _Body(detail)
          : !async.hasError || async.isLoading
          ? const SkeletonDetail()
          : switch (async.error!) {
              AppException(reason: 'SCHOOL_LOGIN_REQUIRED') => SchoolConnectView(onConnected: retry),
              final error => CourseError(error, onRetry: retry),
            },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.detail);

  final CoursePostDetail detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:post, courseName: _, :postedAt, :content, :attachments, :hasImages) = detail;
    final when = postedAt == null ? postDayText(post) : whenText(postedAt);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s32),
            children: [
              Text(keepWords(post.title), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
              if (when != null) Text(when, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s20),
              if (content.isNotEmpty)
                SelectableText(content, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
              if (hasImages || content.isEmpty) ...[
                const SizedBox(height: AppSpace.s16),
                Text(
                  keepWords(hasImages ? '글에 있는 그림은 집현캠퍼스에서 볼 수 있어요.' : '글로 된 내용이 없어요. 집현캠퍼스에서 열어 보세요.'),
                  style: textTheme.bodyMedium,
                ),
              ],
              if (attachments.isNotEmpty) ...[
                const Divider(height: 40),
                Text('첨부 파일', style: textTheme.titleLarge),
                const SizedBox(height: AppSpace.s8),
                for (final name in attachments)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                    child: Row(
                      spacing: AppSpace.s8,
                      children: [
                        LineIcon(clipPath, size: 20, color: context.colors.fgMuted),
                        Expanded(child: Text(name, style: textTheme.bodyLarge)),
                      ],
                    ),
                  ),
                Text('파일은 집현캠퍼스에서 받을 수 있어요.', style: textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: '집현캠퍼스에서 열기', onPressed: () => openLink(context, post.url)),
        ),
      ],
    );
  }
}
