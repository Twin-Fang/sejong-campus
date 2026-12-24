import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../community/community_providers.dart';
import '../../../community/domain/entities/comment.dart';
import '../../../community/domain/entities/moderation.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../community/presentation/widgets/post_row.dart';
import 'detail_layout.dart';
import 'me_view.dart';

/// 커뮤니티 활동: 내가 쓴 글, 내 댓글, 차단한 학생.
class CommunityView extends ConsumerWidget {
  const CommunityView({super.key, required this.me, required this.onBack});

  final Me me;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = MeView.community.title;
    if (!me.communityConsented) {
      return DetailLayout(
        title: title,
        onBack: onBack,
        footer: [AppButton(label: '커뮤니티 가기', onPressed: () => context.go('/community'))],
        children: const [SizedBox(height: AppSpace.s32), MutedText('커뮤니티에 글을 쓰면 여기에 모여요.', center: true)],
      );
    }
    final async = ref.watch(myActivityProvider);
    final activity = currentOf(async);
    void refetch() => ref.invalidate(myActivityProvider);
    if (activity == null) return DetailPending(title: title, onBack: onBack, async: async, onRetry: refetch);
    return RefetchOnReturn(
      path: '/me',
      onReturn: refetch,
      child: DetailLayout(
        title: title,
        onBack: onBack,
        children: [
          _Section(
            title: '내가 쓴 글',
            empty: '글을 쓰면 여기에 모여요.',
            children: [for (final post in activity.posts) PostRow(post: post)],
          ),
          _Section(
            title: '내 댓글',
            empty: '댓글을 쓰면 여기에 모여요.',
            children: [for (final comment in activity.comments) _CommentLine(comment: comment)],
          ),
          _Section(
            title: '차단한 학생',
            empty: '글이나 댓글의 점 세 개를 누르면 차단할 수 있어요.',
            children: [for (final block in activity.blocks) _BlockLine(key: ValueKey(block.id), block: block)],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.empty, required this.children});

  final String title;
  final String empty;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        if (children.isEmpty) ...[const SizedBox(height: AppSpace.s8), MutedText(empty)] else ...children,
        const SizedBox(height: AppSpace.s40),
      ],
    );
  }
}

class _CommentLine extends StatelessWidget {
  const _CommentLine({required this.comment});

  final MyComment comment;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/community/${comment.postId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.s14),
          Text(comment.content, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpace.s4),
          Text(
            '${comment.postTitle} · ${ago(comment.createdAt)}',
            style: textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle),
          ),
          const SizedBox(height: AppSpace.s14),
          const Divider(),
        ],
      ),
    );
  }
}

class _BlockLine extends ConsumerStatefulWidget {
  const _BlockLine({super.key, required this.block});

  final BlockedStudent block;

  @override
  ConsumerState<_BlockLine> createState() => _BlockLineState();
}

class _BlockLineState extends ConsumerState<_BlockLine> {
  bool _busy = false;

  Future<void> _unblock() async {
    setState(() => _busy = true);
    final done = await attempt(context, () => ref.read(communityRepositoryProvider).unblock(widget.block.id));
    if (!mounted) return;
    // 풀었으면 다시 받은 목록에서 이 줄이 사라진다
    if (done) return ref.invalidate(myActivityProvider);
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(block.author, style: Theme.of(context).textTheme.bodyLarge),
                MutedText('${ago(block.createdAt)} 차단했어요'),
              ],
            ),
          ),
          AppButton(label: '차단 풀기', neutral: true, compact: true, onPressed: _busy ? null : _unblock),
        ],
      ),
    );
  }
}
