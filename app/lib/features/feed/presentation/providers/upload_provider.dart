import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/official_labels.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/story_sticker.dart';
import '../../feed_providers.dart';
import '../photo_tools.dart';
import 'feed_data_providers.dart';

/// 올릴 것. [ratio]가 null이면 스토리이고, [account]가 null이면 내 이름으로 올린다.
typedef UploadDraft = ({
  List<PhotoDraft> photos,
  String content,
  FeedRatio? ratio,
  FeedAudience audience,
  OfficialAccount? account,

  /// 스토리에 얹은 답하는 스티커.
  List<StickerDraft> stickers,
});

class Upload {
  const Upload(this.draft, {this.photoIds = const [], this.error});

  final UploadDraft draft;

  /// 이미 올린 사진. 다시 올릴 때는 그다음부터 한다.
  final List<String> photoIds;
  final Object? error;

  /// 그사이 단체의 이름으로 올릴 수 없게 됐는지.
  bool get isLost => draft.account != null && isAccountLost(error);

  /// 마지막 한 칸은 글을 만드는 몫이다.
  double get progress => (photoIds.length + .3) / (draft.photos.length + 1);
}

/// 올리고 있거나 올리지 못한 피드([story]면 스토리) 하나. 다른 화면으로 가도 이어서 올리고, 로그아웃하면 버린다.
final uploadProvider = NotifierProvider.family<UploadNotifier, Upload?, bool>(UploadNotifier.new);

class UploadNotifier extends Notifier<Upload?> {
  UploadNotifier(this._isStory);

  final bool _isStory;

  @override
  Upload? build() {
    final session = ref.watch(sessionStoreProvider);
    void onSession() {
      if (!session.isLoggedIn) state = null;
    }

    session.addListener(onSession);
    ref.onDispose(() => session.removeListener(onSession));
    return null;
  }

  Future<void> start(UploadDraft draft) {
    state = Upload(draft);
    return retry();
  }

  void cancel() => state = null;

  /// 고른 사진과 적은 글을 그대로 두고 내 이름으로 올린다.
  Future<void> retryAsMe() {
    final Upload(:draft, :photoIds) = state!;
    state = Upload((
      photos: draft.photos,
      content: draft.content,
      ratio: draft.ratio,
      audience: draft.audience,
      account: null,
      stickers: draft.stickers,
    ), photoIds: photoIds);
    return retry();
  }

  Future<void> retry() async {
    final repository = ref.read(feedRepositoryProvider);
    final draft = state!.draft;
    var ids = state!.photoIds;
    bool isGone() => !ref.mounted || !identical(state?.draft.photos, draft.photos);
    state = Upload(draft, photoIds: ids);
    try {
      for (final photo in draft.photos.skip(ids.length).toList()) {
        final bytes = await renderPhoto(photo, draft.ratio?.value);
        if (isGone()) return;
        ids = [...ids, await repository.uploadPhoto(bytes, story: _isStory)];
        if (isGone()) return;
        state = Upload(draft, photoIds: ids);
      }
      if (draft.ratio case final ratio?) {
        await repository.createPost(ids, draft.content, ratio, draft.audience, accountId: draft.account?.id);
      } else {
        await repository.createStory(
          ids.single,
          draft.content,
          draft.audience,
          accountId: draft.account?.id,
          // 단체의 스토리에서는 학생을 언급할 수 없다
          stickers: draft.account == null
              ? draft.stickers
              : draft.stickers.where((it) => it.type != StickerType.mention).toList(),
        );
      }
      if (isGone()) return;
      await _showUploaded(draft.account);
      if (!isGone()) state = null;
    } catch (error) {
      if (!isGone()) state = Upload(draft, photoIds: ids, error: error);
    }
  }

  /// 새로 올린 것이 보이게 다시 받는다. 받지 못해도 올린 것은 그대로라 넘어간다.
  Future<void> _showUploaded(OfficialAccount? account) async {
    ref
      ..invalidate(feedProfileProvider)
      ..invalidate(officialProfileProvider);
    if (_isStory) {
      ref.invalidate(storiesProvider);
      if (ref.exists(storiesProvider)) await ref.read(storiesProvider.future).then((_) {}, onError: (_) {});
    } else {
      final list = feedListProvider(feedQuery);
      if (ref.exists(list)) await ref.read(list.notifier).refresh().then((_) {}, onError: (_) {});
      if (account?.id ?? ref.read(meProvider).value?.id case final author?) {
        ref.invalidate(feedListProvider(memberQuery(author)));
      }
    }
  }
}
