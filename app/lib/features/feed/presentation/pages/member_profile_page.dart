import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/domain/entities/introduction.dart';
import '../../../auth/presentation/pages/public_profile_page.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/profile_report.dart';
import '../../../auth/presentation/widgets/profile_sections.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../me/presentation/providers/me_open_provider.dart';
import '../../../me/presentation/widgets/me_view.dart';
import '../../../official/presentation/widgets/my_officials_row.dart';
import '../../domain/entities/feed_profile.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import '../start_upload.dart';
import '../widgets/feed_menu.dart';
import '../widgets/feed_sheet.dart';
import '../widgets/photo_grid.dart';
import '../widgets/story_ring.dart';
import '../widgets/story_spot.dart';

/// 학생의 프로필. 커뮤니티를 쓰는 학생에게는 사진까지, 아니면 공개한 소개만 보인다.
class MemberProfilePage extends ConsumerWidget {
  const MemberProfilePage({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(consentedProvider)) return _Profile(memberId);
    final me = ref.watch(meProvider);
    // 커뮤니티를 쓰는 학생인지 아직 모른다
    if (me.isLoading) return const BackScaffold(title: '프로필', body: _Skeleton());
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
    final blocks = await showFeedMenuSheet(context, [
      if (isFriend) (value: false, label: '친구 끊기', icon: personPath, isWarning: false),
      (value: true, label: '이 학생 차단하기', icon: FeedGlyph.block, isWarning: true),
    ]);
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
      body = const _Skeleton();
    }
    return BackScaffold(
      title: profile?.member.name ?? '프로필',
      actions: [
        if (profile != null && !profile.mine)
          IconButton(
            tooltip: '프로필 더 보기',
            onPressed: () => _openMenu(profile),
            icon: LineIcon(morePath, color: FeedTone.ink, strokeWidth: 3),
          ),
        const SizedBox(width: AppSpace.s8),
      ],
      body: body,
    );
  }

  Widget _content(FeedProfile profile) {
    final introduction = profile.introduction, headline = introduction?.headline ?? '';
    return AppRefreshView(
      onRefresh: _refresh,
      slivers: [
        SliverList.list(
          children: [
            _head(profile),
            Padding(
              padding: const EdgeInsets.fromLTRB(_side, AppSpace.s12, _side, 0),
              child: Text(aboutOf(profile.member), style: FeedText.s14.tint(FeedTone.sub)),
            ),
            if (headline.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _side),
                child: Text(keepWords(headline), style: FeedText.s14),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(_side, AppSpace.s8, _side, AppSpace.s2),
              child: Row(spacing: 5, children: [for (final button in _buttons(profile)) Expanded(child: button)]),
            ),
            if (profile.mine) const MyOfficialsRow(),
          ],
        ),
        PinnedHeaderSliver(
          child: _Tabs(
            tabs: [
              (_Tab.photos, FeedGlyph.grid, '사진'),
              if (profile.mine) (_Tab.saved, FeedGlyph.bookmark, '저장'),
              (_Tab.about, FeedGlyph.card, '소개'),
            ],
            selected: _tab,
            onSelect: (tab) => setState(() => _tab = tab),
          ),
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
                style: FeedText.s14.tint(FeedTone.sub),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s32)),
      ],
    );
  }

  /// 왼쪽에 얼굴, 오른쪽에 이름과 게시물 수.
  Widget _head(FeedProfile profile) => Padding(
    padding: const EdgeInsets.fromLTRB(_side - _ringSpace, 0, _side, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatar(profile),
        const SizedBox(width: 20 - _ringSpace),
        Expanded(
          child: Padding(
            // 원본도 남의 프로필은 글이 조금 더 아래에 있다
            padding: EdgeInsets.only(top: _ringSpace + (profile.mine ? -1 : 7)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.member.name, style: FeedText.s14.strong),
                const SizedBox(height: AppSpace.s10),
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${profile.postCount}', style: FeedText.s16.strong.copyWith(height: 18 / 16)),
                      const Text('게시물', style: FeedText.s14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  /// 볼 스토리가 있으면 줄을 두르고, 누르면 스토리가 열린다.
  Widget _avatar(FeedProfile profile) {
    final id = widget.memberId;
    final face = StorySpot(
      id: id,
      child: StoryRing(
        profile.member.avatar,
        face: 88,
        gap: _ringSpace - 3,
        seen: profile.hasStory ? profile.mine || profile.storySeen : null,
      ),
    );
    if (!profile.hasStory) return face;
    void open() => openScreen(GoRouter.of(context), '/community/stories/$id', behind: '/members/$id');
    return Semantics(
      button: true,
      label: '${profile.member.name} 님의 스토리 보기',
      excludeSemantics: true,
      onTap: open,
      child: GestureDetector(onTap: open, child: face),
    );
  }

  List<Widget> _buttons(FeedProfile profile) {
    final id = widget.memberId;
    if (profile.mine) {
      return [
        _Button(
          label: '프로필 고치기',
          onTap: () {
            ref.read(meOpenProvider.notifier).view(MeView.profile);
            context.go('/me');
          },
        ),
        // 사진이 없으면 아래에 큰 안내가 있다
        if (profile.postCount > 0) _Button(label: '사진 올리기', onTap: () => startUpload(context, ref, story: false)),
      ];
    }
    return switch (profile.relation) {
      FriendRelation.none => [
        _Button(
          label: '친구 추가하기',
          isMain: true,
          onTap: _busy ? null : () => _changeFriend(() => _repository.requestFriend(id), '친구 요청을 보냈어요'),
        ),
      ],
      FriendRelation.requested => [_Button(label: '친구 요청을 보냈어요', onTap: _busy ? null : () => _removeFriend(profile))],
      FriendRelation.received => [
        _Button(
          label: '친구 요청 받기',
          isMain: true,
          onTap: _busy ? null : () => _changeFriend(() => _repository.acceptFriend(id), '친구가 됐어요'),
        ),
      ],
      FriendRelation.friend => [
        _Button(label: '친구예요', onTap: _busy ? null : () => _removeFriend(profile)),
        _Button(label: '채팅하기', onTap: _busy ? null : _openChat),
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

/// 양옆의 여백과, 얼굴 둘레에서 스토리 줄이 차지하는 폭.
const _side = 15.5;
const _ringSpace = 6.0;

/// 프로필의 낮은 단추. 보이는 높이는 32이고 누르는 자리는 위아래로 6씩 더 넓다.
class _Button extends StatelessWidget {
  const _Button({required this.label, required this.onTap, this.isMain = false});

  final String label;
  final VoidCallback? onTap;
  final bool isMain;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        margin: const EdgeInsets.symmetric(vertical: AppSpace.s6),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s4),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: isMain ? FeedTone.go : FeedTone.fill, borderRadius: BorderRadius.circular(8)),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: FeedText.s14.strong.tint(isMain ? AppColors.onSolid : FeedTone.ink),
        ),
      ),
    ),
  );
}

/// 아이콘만 있는 탭. 내리면 머리줄 아래에 붙는다.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.tabs, required this.selected, required this.onSelect});

  final List<(_Tab, String, String)> tabs;
  final _Tab selected;
  final ValueChanged<_Tab> onSelect;

  /// 사진 격자는 칸을 꽉 채운 그림이라 다른 아이콘보다 작게 둔다.
  double _iconSize(String icon) => icon == FeedGlyph.grid ? 24 : 27;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.onSolid,
      border: Border(bottom: BorderSide(color: FeedTone.fill)),
    ),
    child: Row(
      children: [
        for (final (tab, icon, label) in tabs)
          Expanded(
            child: Semantics(
              button: true,
              selected: tab == selected,
              label: label,
              excludeSemantics: true,
              onTap: () => onSelect(tab),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (tab == selected) return;
                  AppHaptics.select();
                  onSelect(tab);
                },
                child: SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned(
                        top: 26 - _iconSize(icon) / 2,
                        child: LineIcon(
                          icon,
                          size: _iconSize(icon),
                          color: tab == selected ? FeedTone.ink : FeedTone.sub,
                          filled: icon == FeedGlyph.grid,
                          strokeWidth: icon == FeedGlyph.grid ? .6 : 2,
                        ),
                      ),
                      if (tab == selected) const SizedBox(width: 65, height: 2, child: ColoredBox(color: FeedTone.ink)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// 프로필을 불러오는 동안의 자리.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: const Padding(
      padding: EdgeInsets.fromLTRB(_side, _ringSpace, _side, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          Row(
            spacing: 20,
            children: [
              Skeleton(width: 88, height: 88, radius: 44),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s8,
                children: [Skeleton(width: 60, height: 14), Skeleton(width: 40, height: 28)],
              ),
            ],
          ),
          Skeleton(width: 150, height: 14),
          Skeleton(height: 32, radius: 8),
        ],
      ),
    ),
  );
}
