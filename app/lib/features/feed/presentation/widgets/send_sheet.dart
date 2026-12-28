import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/links/share_text.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../friend/presentation/friend_labels.dart' show searchPath;
import '../../domain/entities/feed_member.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/story.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/send_places_provider.dart';
import 'feed_sheet.dart';
import 'story_ring.dart';

// 서버 FeedShareRequest와 맞춘다
const _maxPlaces = 10;
const _maxLength = 1000;

/// 판이 가운데에 섰을 때의 높이.
const _portion = .61;
const _face = 74.0;

/// 피드의 글을 채팅으로 보내는 판.
Future<void> showPostSendSheet(BuildContext context, FeedPost post) => _show(
  context,
  target: (kind: FeedTargetKind.post, id: post.id),
  path: '/community/feed/${post.id}',
  audience: post.audience,
);

/// 스토리를 채팅으로 보내는 판.
Future<void> showStorySendSheet(BuildContext context, FeedMember author, Story story) => _show(
  context,
  target: (kind: FeedTargetKind.story, id: story.id),
  path: '/community/stories/${author.id}?story=${story.id}',
  audience: story.audience,
);

Future<void> _show(
  BuildContext context, {
  required FeedTarget target,
  required String path,
  required FeedAudience audience,
}) => showFeedSheet<void>(
  context,
  transparent: true,
  builder: (_) => _SendSheet(target: target, url: webUrl(path), isFriendsOnly: audience == FeedAudience.friends),
);

class _SendSheet extends ConsumerStatefulWidget {
  const _SendSheet({required this.target, required this.url, required this.isFriendsOnly});

  final FeedTarget target;

  /// 링크로 보낼 주소.
  final String url;
  final bool isFriendsOnly;

  @override
  ConsumerState<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState extends ConsumerState<_SendSheet> {
  final _query = TextEditingController();
  final _text = TextEditingController();
  final _queryFocus = FocusNode();
  final _textFocus = FocusNode();

  /// 보냈는지 모른 채 다시 보내도 한 번만 남게 같은 값을 쓴다.
  final _messageId = newId();
  final _picked = <String>{};
  final _sent = <String>{};

  /// 보내지 못한 곳과 그 까닭.
  Map<String, String> _failed = const {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final it in [_query, _queryFocus, _textFocus]) {
      it.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _text.dispose();
    _queryFocus.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    if (!_picked.contains(id) && _picked.length == _maxPlaces) {
      AppHaptics.error();
      return showErrorNotice(context, '한 번에 $_maxPlaces곳까지 보낼 수 있어요.');
    }
    AppHaptics.select();
    setState(() => _picked.remove(id) || _picked.add(id));
  }

  Future<void> _send(List<SendPlace> places) async {
    final chosen = places.where((place) => _picked.contains(place.id)).toList();
    List<String> idsOf({required bool isRoom}) => [
      for (final place in chosen)
        if (place.isRoom == isRoom) place.id,
    ];
    setState(() => _busy = true);
    var results = const <ShareResult>[];
    final answered = await attempt(
      context,
      () async => results = await ref
          .read(feedRepositoryProvider)
          .share(
            widget.target,
            _messageId,
            roomIds: idsOf(isRoom: true),
            friendIds: idsOf(isRoom: false),
            content: _text.text.trim(),
          ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!answered) return;
    final missed = {
      for (final (:placeId, :sent, :message) in results)
        if (!sent) placeId: message ?? '잠시 뒤 다시 시도해 주세요.',
    };
    if (missed.isEmpty) {
      AppHaptics.light();
      final only = chosen.length == 1 ? chosen.single : null;
      showNotice(
        context,
        only == null
            ? '${chosen.length}곳에 보냈어요'
            : only.isGroup
            ? '${only.name}에 보냈어요'
            : '${only.name} 님에게 보냈어요',
      );
      return Navigator.pop(context);
    }
    AppHaptics.error();
    setState(() {
      _sent.addAll(_picked.where((id) => !missed.containsKey(id)));
      _failed = missed;
      _picked
        ..clear()
        ..addAll(missed.keys);
    });
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: widget.url));
    if (mounted) showNotice(context, '링크를 복사했어요');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sendPlacesProvider);
    final places = async.isReloading ? null : async.value;
    final media = MediaQuery.of(context);
    return FeedDragSheet(
      portion: _portion,
      expanded: _queryFocus.hasFocus || _textFocus.hasFocus,
      header: _header(),
      builder: (_, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _list(async, places, scroll)),
          Padding(
            padding: EdgeInsets.only(bottom: max(media.viewInsets.bottom, media.viewPadding.bottom)),
            child: _picked.isNotEmpty
                ? _writer(places!)
                : media.viewInsets.bottom > 0
                ? null
                : _more(),
          ),
        ],
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
    child: Row(
      spacing: 7,
      children: [
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            decoration: BoxDecoration(color: FeedTone.fill, borderRadius: BorderRadius.circular(22)),
            child: Row(
              spacing: AppSpace.s10,
              children: [
                const LineIcon(searchPath, size: 20, color: FeedTone.sub),
                Expanded(
                  child: TextField(
                    controller: _query,
                    focusNode: _queryFocus,
                    textInputAction: TextInputAction.search,
                    autocorrect: false,
                    style: FeedText.s16,
                    cursorColor: FeedTone.go,
                    decoration: InputDecoration.collapsed(
                      hintText: '이름으로 찾기',
                      hintStyle: FeedText.s16.tint(FeedTone.sub),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: '닫기',
          onPressed: () => Navigator.pop(context),
          style: IconButton.styleFrom(
            fixedSize: const Size(44, 44),
            padding: EdgeInsets.zero,
            backgroundColor: FeedTone.fill,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const LineIcon(FeedGlyph.close, size: 16, color: FeedTone.ink, strokeWidth: 3),
        ),
      ],
    ),
  );

  Widget _list(AsyncValue<Object?> async, List<SendPlace>? places, ScrollController scroll) {
    // 비어 있거나 기다리는 동안에도 끌어서 판을 움직일 수 있게 스크롤에 담는다
    Widget only(Widget child) => SingleChildScrollView(controller: scroll, child: child);
    if (places == null && async.hasError && !async.isLoading) {
      return only(
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: SectionFailed(
            '보낼 곳을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
            onRetry: () => ref.invalidate(sendPlacesProvider),
          ),
        ),
      );
    }
    if (places != null && places.isEmpty) {
      return only(
        EmptyView(
          icon: peoplePath,
          title: '받을 친구를 추가해 보세요',
          message: '친구를 추가하면 여기에서 바로 보낼 수 있어요.',
          actionLabel: '친구 추가하기',
          onAction: () {
            final router = GoRouter.of(context);
            Navigator.pop(context);
            router.push('/friends');
          },
        ),
      );
    }
    final query = _query.text.trim().toLowerCase();
    final shown = places?.where((place) => place.name.toLowerCase().contains(query)).toList();
    if (shown != null && shown.isEmpty) {
      return only(
        Padding(
          padding: const EdgeInsets.all(AppSpace.s40),
          child: Text('이름을 다시 확인해 주세요.', textAlign: TextAlign.center, style: FeedText.s14.tint(FeedTone.sub)),
        ),
      );
    }
    return CustomScrollView(
      controller: scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (widget.isFriendsOnly)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s10, AppSpace.s16, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                keepWords(
                  '친구에게만 보이는 ${widget.target.kind == FeedTargetKind.story ? '스토리예요' : '글이에요'}. 볼 수 없는 사람에게는 내용이 보이지 않아요.',
                ),
                style: FeedText.s12,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(15, AppSpace.s20, 15, 0),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              // 얼굴과 이름 두 줄, 다음 줄과의 사이. 큰 글자에서는 이름만큼 늘어난다
              mainAxisExtent: _face + 20 + MediaQuery.textScalerOf(context).scale(32),
            ),
            itemCount: shown?.length ?? 6,
            itemBuilder: (_, index) => shown == null ? const _PlaceSkeleton() : _place(shown[index]),
          ),
        ),
      ],
    );
  }

  Widget _place(SendPlace place) {
    final isSent = _sent.contains(place.id);
    return _Place(
      place,
      isPicked: _picked.contains(place.id),
      isSent: isSent,
      onTap: _busy || isSent ? null : () => _toggle(place.id),
    );
  }

  /// 고른 곳이 없을 때의 아래 줄: 링크로 보내기.
  Widget _more() => Container(
    padding: const EdgeInsets.fromLTRB(13, 19, 13, 0),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: FeedTone.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MoreButton(label: '링크 복사', width: 72, icon: FeedGlyph.link, onTap: _copyLink),
        _MoreButton(label: '다른 앱으로 보내기', width: 96, icon: FeedGlyph.share, onTap: () => shareText(widget.url)),
      ],
    ),
  );

  /// 함께 보낼 메시지와 보내기. 보내지 못한 곳이 있으면 그 까닭도 적는다.
  Widget _writer(List<SendPlace> places) {
    final missed = places.where((place) => _picked.contains(place.id) && _failed.containsKey(place.id)).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.s16, 0, AppSpace.s16, AppSpace.s12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: FeedTone.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (missed.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .15),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: AppSpace.s12),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text('보내지 못한 곳이 있어요', style: FeedText.s12.strong.tint(FeedTone.warn)),
                      for (final place in missed)
                        Text(keepWords('${place.name} · ${_failed[place.id]}'), style: FeedText.s12),
                    ],
                  ),
                ),
              ),
            ),
          TextField(
            controller: _text,
            focusNode: _textFocus,
            minLines: 1,
            maxLines: 3,
            maxLength: _maxLength,
            style: FeedText.s14,
            cursorColor: FeedTone.go,
            decoration: InputDecoration(
              hintText: '메시지 쓰기...',
              hintStyle: FeedText.s14.tint(FeedTone.sub),
              counterText: '',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          FilledButton(
            onPressed: _busy ? null : () => _send(places),
            style: FilledButton.styleFrom(
              backgroundColor: FeedTone.go,
              foregroundColor: AppColors.onSolid,
              disabledBackgroundColor: FeedTone.go.withValues(alpha: .5),
              disabledForegroundColor: AppColors.onSolid,
              minimumSize: const Size.fromHeight(44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              textStyle: FeedText.s14.strong,
            ),
            child: Text(
              missed.isNotEmpty
                  ? '다시 보내기'
                  : _picked.length > 1
                  ? '${_picked.length}곳에 보내기'
                  : '보내기',
            ),
          ),
        ],
      ),
    );
  }
}

/// 보낼 곳 하나: 동그란 얼굴과 이름. 고르면 체크가 붙는다.
class _Place extends StatelessWidget {
  const _Place(this.place, {required this.isPicked, required this.isSent, required this.onTap});

  static const _pair = 56.0;

  final SendPlace place;
  final bool isPicked;
  final bool isSent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      selected: isPicked,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: isSent ? .5 : 1,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox.square(dimension: _face, child: _faces()),
                  if (isPicked)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FeedTone.go,
                          border: Border.all(color: AppColors.onSolid, width: 2),
                        ),
                        child: const LineIcon(checkPath, size: 14, color: AppColors.onSolid, strokeWidth: 3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                child: Text(
                  keepWords(place.name),
                  maxLines: isSent ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: FeedText.s12.tint(FeedTone.ink),
                ),
              ),
              if (isSent) const Text('보냈어요', style: FeedText.s12),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _faces() => switch (place.avatars) {
    [final first, final second, ...] => Stack(
      children: [
        RoundFace(first, size: _pair),
        Positioned(
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.onSolid, spreadRadius: 2)],
            ),
            child: RoundFace(second, size: _pair),
          ),
        ),
      ],
    ),
    [final only] => RoundFace(only, size: _face),
    _ => DecoratedBox(
      decoration: const BoxDecoration(shape: BoxShape.circle, color: FeedTone.fill),
      child: Center(child: LineIcon(place.isGroup ? peoplePath : personPath, size: 36, color: FeedTone.ink)),
    ),
  };
}

class _PlaceSkeleton extends StatelessWidget {
  const _PlaceSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    spacing: AppSpace.s10,
    children: [
      Skeleton(width: _face, height: _face, radius: _face / 2),
      Skeleton(width: 48, height: 12),
    ],
  );
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.label, required this.width, required this.icon, required this.onTap});

  final String label;
  final double width;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            spacing: AppSpace.s6,
            children: [
              Container(
                width: 66,
                height: 66,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: FeedTone.fill),
                child: LineIcon(icon, size: 26, color: FeedTone.ink),
              ),
              Text(keepWords(label), textAlign: TextAlign.center, style: FeedText.s12.tint(FeedTone.ink)),
            ],
          ),
        ),
      ),
    ),
  );
}
