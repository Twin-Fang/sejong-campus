import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../feed/presentation/feed_labels.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart';
import '../../../feed/presentation/start_upload.dart';
import '../../../feed/presentation/widgets/feed_menu.dart';
import '../../../feed/presentation/widgets/photo_grid.dart';
import '../../../feed/presentation/widgets/upload_banner.dart';
import '../../../shop/presentation/providers/shop_data_providers.dart' show accountDealsProvider;
import '../../../shop/presentation/widgets/account_deals.dart';
import '../../domain/entities/official.dart';
import '../../official_providers.dart';
import '../official_labels.dart';
import '../providers/official_data_providers.dart';
import '../widgets/follow_buttons.dart';
import '../widgets/official_logo.dart';
import '../widgets/official_panels.dart';
import '../widgets/official_view.dart';

enum _Tab { photos, events, deals, recruits, about }

/// 단체의 프로필. [tab]은 먼저 볼 탭이고, 모르는 이름이면 사진이다.
class OfficialProfilePage extends StatelessWidget {
  const OfficialProfilePage({super.key, required this.id, this.tab});

  final String id;
  final String? tab;

  @override
  Widget build(BuildContext context) => OfficialView(
    id: id,
    title: '프로필',
    builder: (account) =>
        account.open ? _Profile(account, tab: _Tab.values.asNameMap()[tab] ?? _Tab.photos) : _Closed(account),
  );
}

class _Profile extends ConsumerStatefulWidget {
  const _Profile(this.account, {required this.tab});

  final OfficialProfile account;
  final _Tab tab;

  @override
  ConsumerState<_Profile> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<_Profile> {
  static const _logo = 76.0;

  late _Tab _tab = widget.tab == _Tab.recruits && !widget.account.isClub ? _Tab.photos : widget.tab;

  OfficialProfile get _account => widget.account;

  FeedQuery get _query => memberQuery(_account.id);

  Future<void> _refresh() async {
    ref.invalidate(officialProfileProvider(_account.id));
    try {
      await Future.wait([
        ref.read(officialProfileProvider(_account.id).future),
        if (_tab == _Tab.photos) ref.read(feedListProvider(_query).notifier).refresh(),
        if (_tab == _Tab.events) refreshOfficialEvents(ref, _account.id),
        if (_tab == _Tab.deals) ref.refresh(accountDealsProvider(_account.id).future),
      ]);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  void _leave() => context.canPop() ? context.pop() : context.go(CommunityTab.feed.path);

  Future<void> _openMenu() async {
    final repository = ref.read(officialRepositoryProvider);
    final id = _account.id;
    final blocks = await showChoiceSheet(
      context,
      title: '무엇을 할까요?',
      choices: const [(value: false, label: '신고하기', detail: null), (value: true, label: '이 계정 차단하기', detail: null)],
    );
    if (blocks == null || !mounted) return;
    if (!blocks) return askReport(context, (reason) => repository.report(id, reason));
    await blockAuthor(context, ref, id, () => repository.block(id), _leave, isOfficial: true);
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '프로필',
    actions: [
      if (_account.role == null)
        IconButton(
          tooltip: '계정 더 보기',
          onPressed: _openMenu,
          icon: LineIcon(morePath, color: context.colors.fgSubtle),
        ),
      const SizedBox(width: AppSpace.s8),
    ],
    body: AppRefreshView(
      onRefresh: _refresh,
      slivers: [
        SliverList.list(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
              child: _head(),
            ),
            if (_account.role != null) const UploadBanner(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: AppLineTabs(
                options: [
                  (_Tab.photos, _account.postCount == 0 ? '사진' : '사진 ${_account.postCount}'),
                  (_Tab.events, '행사'),
                  (_Tab.deals, '제휴'),
                  if (_account.isClub) (_Tab.recruits, '모집'),
                  (_Tab.about, '소개'),
                ],
                selected: _tab,
                onSelect: (tab) => setState(() => _tab = tab),
              ),
            ),
          ],
        ),
        if (_tab == _Tab.photos)
          PhotoGrid(query: _query, behind: accountPath(_account.id), empty: _empty())
        else if (_tab == _Tab.deals)
          AccountDeals(_account.id, path: accountPath(_account.id), isManaged: _account.role != null)
        else
          SliverToBoxAdapter(
            child: switch (_tab) {
              _Tab.events => OfficialEvents(_account.id),
              _Tab.recruits => OfficialRecruits(_account.id),
              _ => OfficialAbout(_account),
            },
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s32)),
      ],
    ),
  );

  Widget _head() {
    final textTheme = Theme.of(context).textTheme;
    final OfficialProfile(:id, :name, :kind, :introduction) = _account;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpace.s16,
          children: [
            _face(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: OfficialName(keepWords(name), style: textTheme.headlineSmall, markSize: 20, maxLines: null),
                  ),
                  Text(keepWords('$kind · 팔로워 ${_withCommas(_account.followerCount)}명'), style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
        if (introduction.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s14),
          Text(keepWords(introduction), style: textTheme.bodyLarge),
        ],
        const SizedBox(height: AppSpace.s16),
        if (_account.account case final account?)
          ButtonsInRow([
            AppButton(label: '운영자 관리', neutral: true, onPressed: () => context.push('${accountPath(id)}/operators')),
            AppButton(
              label: '글 올리기',
              onPressed: () => chooseUpload(context, ref, account: account),
            ),
          ])
        else
          FollowButtons(_account),
        const SizedBox(height: AppSpace.s8),
      ],
    );
  }

  /// 볼 스토리가 있으면 줄을 두르고, 누르면 스토리가 열린다.
  Widget _face() {
    final OfficialProfile(:id, :name, :logoUrl, :hasStory, :storySeen) = _account;
    final logo = OfficialLogo(name: name, url: logoUrl, size: _logo);
    if (!hasStory) return logo;
    void open() => openScreen(GoRouter.of(context), '/community/stories/$id', behind: accountPath(id));
    return Semantics(
      container: true,
      button: true,
      label: '$name의 스토리 보기',
      excludeSemantics: true,
      onTap: open,
      child: GestureDetector(
        onTap: open,
        child: Container(
          padding: const EdgeInsets.all(AppSize.selectedStroke),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: storySeen ? context.colors.strokeWeak : context.colors.fgBrand,
              width: AppSize.selectedStroke,
            ),
          ),
          child: logo,
        ),
      ),
    );
  }

  Widget _empty() => EmptyView(
    icon: photoPath,
    title: _account.role == null ? '아직 올린 사진이 없어요' : '첫 사진을 올려 보세요',
    message: '사진을 올리면 여기에 모여요.',
  );
}

String _withCommas(int count) => '$count'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// 멈췄거나 지운 계정. 맡은 학생에게만 보인다.
class _Closed extends StatelessWidget {
  const _Closed(this.account);

  final OfficialProfile account;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BackScaffold(
      title: '프로필',
      body: Padding(
        padding: const EdgeInsets.all(AppSpace.s20),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    spacing: AppSpace.s8,
                    children: [
                      Opacity(
                        opacity: .5,
                        child: OfficialLogo(name: account.name, url: account.logoUrl, size: 84),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      Text(
                        keepWords(account.deleted ? '세종캠퍼스가 이 계정을 닫았어요' : '지금은 볼 수 없는 계정이에요'),
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall,
                      ),
                      if (account.stopReason case final reason? when !account.deleted)
                        Text(keepWords('까닭: $reason'), textAlign: TextAlign.center, style: textTheme.bodyLarge),
                      Text(
                        keepWords(
                          account.deleted
                              ? '올린 글과 스토리, 학생 소식도 보이지 않아요. 궁금한 점은 문의해 주세요.'
                              : '올린 글은 그대로 보관하고 있어요. 다시 열리면 알려 줄게요.',
                        ),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AppButton(label: '문의하기', onPressed: () => context.push('/me/inquiries')),
          ],
        ),
      ),
    );
  }
}
