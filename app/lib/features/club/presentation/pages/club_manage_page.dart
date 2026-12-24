import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_links.dart';
import '../widgets/managed_club_view.dart';

class ClubManagePage extends ConsumerStatefulWidget {
  const ClubManagePage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubManagePage> createState() => _ClubManagePageState();
}

class _ClubManagePageState extends ConsumerState<ClubManagePage> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// 되면 true, 안 되면 까닭을 알리고 false다.
  Future<bool> _attempt(Future<void> Function() action, String done) async {
    try {
      await action();
      if (!mounted) return false;
      showNotice(context, done);
      return true;
    } catch (error) {
      AppHaptics.error();
      if (mounted) showErrorNotice(context, errorMessageOf(error));
      return false;
    }
  }

  Future<void> _delete(ClubPost post) async {
    if (!await showConfirmDialog(context, title: '이 글을 지울까요?', message: '지우면 되돌릴 수 없어요.', confirmLabel: '지우기')) return;
    if (await _attempt(() => ref.read(clubRepositoryProvider).deletePost(widget.id, post.id), '글을 지웠어요')) {
      refreshClub(ref, widget.id);
    }
  }

  Future<void> _transfer(String name) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '$name 운영을 넘길까요?',
      message: '넘기면 나는 운영진에서 빠져요. 부원 명단에도 없으면 동아리 채팅방에서도 나가요. 다시 맡으려면 새 운영진에게 넘겨받아야 해요.',
      confirmLabel: '넘기기',
    );
    if (!confirmed) return;
    final code = _code.text.trim();
    if (await _attempt(() => ref.read(clubRepositoryProvider).transfer(widget.id, code), '동아리를 넘겼어요')) {
      ref.invalidate(myClubsProvider);
      if (mounted) context.canPop() ? context.pop() : context.go('/clubs/mine');
    }
  }

  @override
  Widget build(BuildContext context) =>
      ManagedClubView(id: widget.id, title: '동아리 관리', waiting: const SkeletonSections(), builder: _content);

  Widget _content(Club club) {
    final textTheme = Theme.of(context).textTheme;
    final base = '/clubs/${widget.id}/manage';
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Text(club.basics.name, style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        AppButton(label: '소개 고치기', neutral: true, onPressed: () => context.push('$base/introduction')),
        const SizedBox(height: AppSpace.s8),
        ClubMemberLinks(clubId: widget.id),
        for (final (type, title, empty, write) in const [
          (ClubPostType.recruit, '모집 글', '모집 글을 올리면 동아리 목록 맨 위에 보여요.', '모집 글 쓰기'),
          (ClubPostType.news, '소식', '공연, 전시, 행사를 알려 보세요.', '소식 쓰기'),
        ]) ...[
          const SizedBox(height: AppSpace.s28),
          Semantics(header: true, child: Text(title, style: textTheme.titleLarge)),
          const SizedBox(height: AppSpace.s8),
          if (!club.posts.any((post) => post.type == type)) Text(keepWords(empty), style: textTheme.bodyMedium),
          for (final post in club.posts.where((post) => post.type == type)) _post(post, base),
          const SizedBox(height: AppSpace.s8),
          AppButton(label: write, neutral: true, onPressed: () => context.push('$base/posts/new?type=${type.name}')),
        ],
        const SizedBox(height: AppSpace.s28),
        Semantics(header: true, child: Text('다음 운영진에게 넘기기', style: textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords('받을 사람의 "내 동아리" 화면에 있는 코드를 적으면 바로 넘어가요.'), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s12),
        AppTextField(label: '받을 사람의 코드', controller: _code, maxLength: 8),
        const SizedBox(height: AppSpace.s12),
        ListenableBuilder(
          listenable: _code,
          builder: (_, _) => AppButton(
            label: '넘기기',
            neutral: true,
            onPressed: _code.text.trim().length == 8 ? () => _transfer(club.basics.name) : null,
          ),
        ),
      ],
    );
  }

  Widget _post(ClubPost post, String base) {
    final textTheme = Theme.of(context).textTheme;
    final recruit = post.recruit;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(keepWords(post.title), style: textTheme.bodyLarge),
          Text(
            recruit == null ? '${monthDay(post.createdAt)}에 올렸어요' : recruitLabel(recruit),
            style: textTheme.bodyMedium,
          ),
          if (post.hidden) Text('지금은 운영진만 볼 수 있어요.', style: textTheme.bodyMedium),
          Row(
            spacing: AppSpace.s20,
            children: [
              AppLinkButton(label: '고치기', onPressed: () => context.push('$base/posts/${post.id}')),
              AppLinkButton(label: '지우기', onPressed: () => _delete(post)),
            ],
          ),
        ],
      ),
    );
  }
}
