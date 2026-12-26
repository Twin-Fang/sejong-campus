import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/domain/entities/introduction.dart';
import '../../../auth/presentation/pages/public_profile_page.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../auth/presentation/widgets/profile_report.dart';
import '../../../auth/presentation/widgets/profile_sections.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../me/presentation/providers/me_open_provider.dart';
import '../../../me/presentation/widgets/me_view.dart';
import '../../../official/presentation/widgets/my_officials_row.dart';
import '../../domain/entities/feed_profile.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';
import '../start_upload.dart';
import '../widgets/feed_menu.dart';
import '../widgets/photo_grid.dart';

/// 학생의 프로필. 커뮤니티를 쓰는 학생에게는 사진까지, 아니면 공개한 소개만 보인다.
class MemberProfilePage extends ConsumerWidget {
  const MemberProfilePage({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(consentedProvider)) return _Profile(memberId);
    final me = ref.watch(meProvider);
    // 커뮤니티를 쓰는 학생인지 아직 모른다
    if (me.isLoading) return const BackScaffold(title: '프로필', body: ProfileSkeleton());
    return PublicProfilePage(memberId: memberId);
  }
}

enum _Tab { photos, saved, about }

class _Profile extends ConsumerStatefulWidget {
  const _Profile(this.memberId);

  final String memberId;

  @override
  ConsumerState<_Profile> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<_Profile> {
  _Tab _tab = _Tab.photos;
  bool _busy = false;

  FeedRepository get _repository => ref.read(feedRepositoryProvider);

  FeedQuery get _query => _tab == _Tab.saved ? savedQuery : memberQuery(widget.memberId);

  void _reload() => ref.invalidate(feedProfileProvider(widget.memberId));

  Future<void> _refresh() async {
    _reload();
    try {
      await Future.wait([
        ref.read(feedProfileProvider(widget.memberId).future),
        if (_tab != _Tab.about) ref.read(feedListProvider(_query).notifier).refresh(),
      ]);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/community');

  /// 친구 사이가 바뀌면 볼 수 있는 사진도 바뀐다.
  Future<void> _changeFriend(Future<void> Function() change, String done) async {
    setState(() => _busy = true);
    final changed = await attempt(context, change);
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
    if (!changed) return;
    AppHaptics.success();
    showNotice(context, done);
    ref
      ..invalidate(friendCountProvider)
      ..invalidate(storiesProvider)
      ..invalidate(feedListProvider);
  }

  Future<void> _openChat() async {
    setState(() => _busy = true);
    String? room;
    await attempt(context, () async => room = await _repository.openChat(widget.memberId));
    if (!mounted) return;
    setState(() => _busy = false);
    if (room != null) await context.push('/chat/$room');
  }

  Future<void> _removeFriend(FeedProfile profile) async {
    final isFriend = profile.relation == FriendRelation.friend;
    final confirmed = await showConfirmDialog(
      context,
      title: isFriend ? '친구를 끊을까요?' : '친구 요청을 거둘까요?',
      message: isFriend ? '서로에게 친구에게만 보인 사진과 스토리가 보이지 않아요.' : '언제든 다시 보낼 수 있어요.',
      confirmLabel: isFriend ? '친구 끊기' : '요청 거두기',
    );
    if (!confirmed || !mounted) return;
    await _changeFriend(() => _repository.removeFriend(widget.memberId), isFriend ? '친구를 끊었어요' : '요청을 거뒀어요');
  }

  Future<void> _openMenu(FeedProfile profile) async {
    final isFriend = profile.relation == FriendRelation.friend;
    final blocks = await showChoiceSheet(
      context,
      title: '무엇을 할까요?',
      choices: [
        if (isFriend) (value: false, label: '친구 끊기', detail: null),
        (value: true, label: '이 학생 차단하기', detail: null),
      ],
    );
    if (blocks == null || !mounted) return;
    if (!blocks) return _removeFriend(profile);
    await blockAuthor(context, ref, widget.memberId, () => _repository.blockMember(widget.memberId), _leave);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(feedProfileProvider(widget.memberId));
    final profile = async.isReloading ? null : async.value;
    final Widget body;
    if (profile != null) {
      body = _content(profile);
    } else if (async.hasError && !async.isLoading) {
      final error = async.error!;
      // 주소가 회원 번호 모양이 아니면 400이다
      final missing = error is AppException && (error.statusCode == 404 || error.statusCode == 400);
      body = missing
          ? MessageView(
              scene: SolidScene.lost,
              title: '프로필을 찾지 못했어요',
              message: '없거나 볼 수 없는 프로필이에요.',
              actionLabel: '뒤로 가기',
              onAction: _leave,
            )
          : MessageView.error(error, title: '프로필을 불러오지 못했어요', onRetry: _reload);
    } else {
      body = const ProfileSkeleton();
    }
    return BackScaffold(
      title: '프로필',
      actions: [
        if (profile != null && !profile.mine)
          IconButton(
            tooltip: '프로필 더 보기',
            onPressed: () => _openMenu(profile),
            icon: LineIcon(morePath, color: context.colors.fgSubtle),
          ),
        const SizedBox(width: AppSpace.s8),
      ],
      body: body,
    );
  }

  Widget _content(FeedProfile profile) {
    final member = profile.member;
    final introduction = profile.introduction;
    return AppRefreshView(
      onRefresh: _refresh,
      slivers: [
        SliverList.list(
          children: [
            const SizedBox(height: AppSpace.s8),
            ProfileTop(
              avatar: _avatar(profile),
              name: member.name,
              about: aboutOf(member),
              headline: introduction?.headline ?? '',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s20),
              child: Row(
                spacing: AppSpace.s8,
                children: [for (final button in _buttons(profile)) Expanded(child: button)],
              ),
            ),
            if (profile.mine) const MyOfficialsRow(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: AppLineTabs(
                options: [
                  (_Tab.photos, profile.postCount == 0 ? '사진' : '사진 ${profile.postCount}'),
                  if (profile.mine) (_Tab.saved, '저장'),
                  (_Tab.about, '소개'),
                ],
                selected: _tab,
                onSelect: (tab) => setState(() => _tab = tab),
              ),
            ),
          ],
        ),
        if (_tab == _Tab.about)
          SliverToBoxAdapter(child: _about(profile, introduction))
        else
          PhotoGrid(
            key: ValueKey(_query),
            query: _query,
            behind: '/members/${widget.memberId}',
            empty: _empty(profile),
          ),
        if (_tab == _Tab.photos && !profile.mine && profile.relation != FriendRelation.friend && profile.postCount > 0)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s20),
              child: Text(
                keepWords('친구가 되면 친구에게만 보인 사진도 볼 수 있어요.'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s32)),
      ],
    );
  }

  /// 볼 스토리가 있으면 줄을 두르고, 누르면 스토리가 열린다.
  Widget _avatar(FeedProfile profile) {
    final avatar = AvatarImage(profile.member.avatar, size: AppSize.avatarLarge);
    if (!profile.hasStory) return avatar;
    final colors = context.colors;
    final id = widget.memberId;
    void open() => openScreen(GoRouter.of(context), '/community/stories/$id', behind: '/members/$id');
    return Semantics(
      button: true,
      label: '${profile.member.name} 님의 스토리 보기',
      excludeSemantics: true,
      onTap: open,
      child: GestureDetector(
        onTap: open,
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s4 + AppSize.selectedStroke),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSize.avatarLarge * AppSize.avatarRadius + 7),
            border: Border.all(
              color: profile.mine || profile.storySeen ? colors.strokeWeak : colors.fgBrand,
              width: AppSize.selectedStroke,
            ),
          ),
          child: avatar,
        ),
      ),
    );
  }

  List<Widget> _buttons(FeedProfile profile) {
    final id = widget.memberId;
    if (profile.mine) {
      return [
        AppButton(
          label: '프로필 고치기',
          neutral: true,
          onPressed: () {
            ref.read(meOpenProvider.notifier).view(MeView.profile);
            context.go('/me');
          },
        ),
        // 사진이 없으면 아래에 큰 안내가 있다
        if (profile.postCount > 0) AppButton(label: '사진 올리기', onPressed: () => startUpload(context, ref, story: false)),
      ];
    }
    return switch (profile.relation) {
      FriendRelation.none => [
        AppButton(
          label: '친구 추가하기',
          onPressed: _busy ? null : () => _changeFriend(() => _repository.requestFriend(id), '친구 요청을 보냈어요'),
        ),
      ],
      FriendRelation.requested => [
        AppButton(label: '친구 요청을 보냈어요', neutral: true, onPressed: _busy ? null : () => _removeFriend(profile)),
      ],
      FriendRelation.received => [
        AppButton(
          label: '친구 요청 받기',
          onPressed: _busy ? null : () => _changeFriend(() => _repository.acceptFriend(id), '친구가 됐어요'),
        ),
      ],
      FriendRelation.friend => [
        AppButton(label: '친구예요', neutral: true, onPressed: _busy ? null : () => _removeFriend(profile)),
        AppButton(label: '채팅하기', onPressed: _busy ? null : _openChat),
      ],
    };
  }

  Widget _empty(FeedProfile profile) => switch ((_tab, profile.mine)) {
    (_Tab.saved, _) => const EmptyView(icon: markPath, title: '마음에 드는 사진을 저장해 보세요', message: '저장한 사진은 나만 볼 수 있어요.'),
    (_, true) => EmptyView(
      icon: photoPath,
      title: '첫 사진을 올려 보세요',
      message: '올린 사진이 여기에 모여요.',
      actionLabel: '사진 올리기',
      onAction: () => startUpload(context, ref, story: false),
    ),
    _ => EmptyView(
      icon: photoPath,
      title: '아직 볼 수 있는 사진이 없어요',
      message: profile.relation == FriendRelation.friend ? '사진을 올리면 여기에 보여요.' : '친구가 되면 친구에게만 보인 사진도 볼 수 있어요.',
    ),
  };

  Widget _about(FeedProfile profile, Introduction? introduction) {
    final hasMore =
        introduction != null &&
        (introduction.links.isNotEmpty || introduction.about.isNotEmpty || profile.interests.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasMore)
          ProfileDetails(introduction: introduction, interests: profile.interests)
        else
          EmptyView(
            icon: personPath,
            title: profile.mine ? '나를 소개해 보세요' : '소개를 공개하지 않았어요',
            message: profile.mine ? '프로필 고치기에서 자기소개와 링크를 넣을 수 있어요.' : '소개를 적고 공개하면 여기에 보여요.',
          ),
        if (introduction != null && !profile.mine) ...[
          const SizedBox(height: AppSpace.s24),
          ProfileReport(memberId: widget.memberId),
        ],
      ],
    );
  }
}
