import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/pending_view.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/writer_picker.dart';
import '../../domain/entities/feed_post.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../photo_tools.dart';
import '../providers/feed_data_providers.dart';
import '../providers/upload_provider.dart';
import '../start_upload.dart';
import '../widgets/crop_view.dart';
import '../widgets/feed_photo.dart';
import '../widgets/photo_thumb.dart';
import '../widgets/upload_parts.dart';

// 서버 FeedPostCreateRequest의 @Size와 맞춘다
const _maxContent = 2000;

/// 자르는 화면의 사진 칸(3:4), 아래의 작은 사진, 글 쓰는 화면의 사진 높이.
const _stage = Size(380, 503);
const _thumb = Size(34, 45);
const _previewHeight = 250.0;

/// 피드에 올리기: 고른 사진을 자르고, 글과 보일 사람을 정한다.
class FeedFormPage extends StatelessWidget {
  const FeedFormPage({super.key, required this.picked});

  /// 주소로 바로 열었으면 사진이 없다.
  final PickedUpload picked;

  @override
  Widget build(BuildContext context) => CommunityGate(
    frame: (body) => BackScaffold(title: '피드에 올리기', body: body),
    builder: (_) => _Form(picked),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.picked);

  final PickedUpload picked;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({
  List<PhotoDraft> photos,
  FeedRatio ratio,
  String content,
  FeedAudience audience,
  OfficialAccount? account,
  bool isWriting,
});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late List<PhotoDraft> _photos = widget.picked.photos;
  int _index = 0;
  FeedRatio _ratio = FeedRatio.portrait;
  bool _isWriting = false;

  /// 누구 이름으로 올릴지. 처음은 늘 내 이름(null)이고, 단체의 프로필에서 왔을 때만 그 단체다.
  late OfficialAccount? _account = widget.picked.account;
  bool _checking = false;
  final _content = TextEditingController();
  late FeedAudience _audience = ref.read(appSettingsProvider).friendsOnly(story: false)
      ? FeedAudience.friends
      : FeedAudience.all;

  @override
  String get draftName => '피드 올리기';

  @override
  _Draft get draft => (
    photos: _photos,
    ratio: _ratio,
    content: _content.text,
    audience: _audience,
    account: _account,
    isWriting: _isWriting,
  );

  @override
  set draft(_Draft kept) {
    _photos = kept.photos;
    _ratio = kept.ratio;
    _content.text = kept.content;
    _audience = kept.audience;
    _account = kept.account;
    _isWriting = kept.isWriting;
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final more = await pickPhotoDrafts(context, max: maxFeedPhotos - _photos.length);
    if (mounted && more.isNotEmpty) setState(() => _photos = [..._photos, ...more]);
  }

  void _remove() => setState(() {
    _photos = [..._photos]..removeAt(_index);
    if (_index == _photos.length) _index--;
  });

  void _setRatio(FeedRatio ratio) => setState(() {
    _ratio = ratio;
    // 비율이 바뀌면 자른 자리가 맞지 않는다
    _photos = [for (final photo in _photos) photo.withCrop(null)];
  });

  // 글을 적었으면 사진 고르기로 돌아갈 때 사라져서 묻는다
  Future<void> _leave() async {
    if (_content.text.trim().isNotEmpty &&
        !await showConfirmDialog(
          context,
          title: '올리지 않고 그만둘까요?',
          message: '고른 사진과 적은 글이 사라져요.',
          confirmLabel: '그만두기',
        )) {
      return;
    }
    if (mounted) _close();
  }

  void _close() => context.canPop() ? context.pop() : context.go(CommunityTab.feed.path);

  /// 단체의 이름이면 한 번 더 묻고, 그사이 빠졌거나 멈췄으면 올리지 않는다. 내 이름으로 저절로 바꾸지 않는다.
  Future<void> _submit() async {
    final account = _account;
    if (account == null) return _send();
    if (!await confirmAsAccount(context, account, story: false) || !mounted) return;
    setState(() => _checking = true);
    final writable = await checkWritable(context, ref, account);
    if (!mounted) return;
    setState(() => _checking = false);
    if (writable == null) return;
    if (writable) return _send();
    if (await askToWriteAsMe(context, account) && mounted) setState(() => _account = null);
  }

  Future<void> _openNews() async {
    final leaves = await showConfirmDialog(
      context,
      title: '올리지 않고 나갈까요?',
      message: '고른 사진과 적은 글이 사라져요.',
      confirmLabel: '나가기',
    );
    if (leaves && mounted) context.pushReplacement('/student-news/new');
  }

  void _send() {
    AppHaptics.success();
    ref.read(uploadProvider(false).notifier).start((
      photos: _photos,
      content: _content.text,
      ratio: _ratio,
      audience: _audience,
      account: _account,
      stickers: const [],
    )).ignore();
    // 올라가는 것은 피드에서 보인다
    context.go(CommunityTab.feed.path);
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) {
      return BackScaffold(
        title: '피드에 올리기',
        body: MessageView(message: '올릴 사진을 먼저 골라 주세요.', actionLabel: '사진 고르기', onAction: _add),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _isWriting ? _backToCrop() : _leave();
      },
      child: _isWriting ? _writePage() : _cropPage(),
    );
  }

  void _backToCrop() => setState(() => _isWriting = false);

  Widget _writePage() {
    final account = _account;
    // 맡은 단체가 있으면 누구 이름으로 올리는지 버튼에도 적는다
    final hasAccounts = account != null || ref.watch(writableOfficialsProvider).isNotEmpty;
    return Scaffold(
      backgroundColor: AppColors.onSolid,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.fromLTRB(15.5, 0, 15.5, 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
              ),
              child: Row(
                children: [
                  UploadRoundButton(
                    label: '뒤로',
                    icon: FeedGlyph.back,
                    onTap: _backToCrop,
                    background: const Color(0xFFF9F9F9),
                    color: FeedTone.ink,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('새 게시물', textAlign: TextAlign.center, style: FeedText.s16.strong),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: _WriteBody(
                isOfficial: account != null,
                isNew: true,
                writer: WriterRow(selected: account, onChanged: (account) => setState(() => _account = account)),
                onNews: _openNews,
                photos: [
                  for (final photo in _photos)
                    PhotoThumb(
                      photo,
                      ratio: _ratio,
                      size: _previewHeight * _ratio.value,
                      height: _previewHeight,
                      radius: 10,
                    ),
                ],
                content: _content,
                audience: _audience,
                onAudience: (audience) {
                  setState(() => _audience = audience);
                  ref.read(appSettingsProvider).setFriendsOnly(audience == FeedAudience.friends, story: false).ignore();
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(15.5, 15, 15.5, 13),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _checking ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: FeedTone.go,
                    disabledBackgroundColor: FeedTone.go.withValues(alpha: .4),
                    disabledForegroundColor: AppColors.onSolid,
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    textStyle: FeedText.s14.strong,
                  ),
                  child: Text(hasAccounts ? keepWords('${account?.name ?? '내'} 이름으로 올리기') : '올리기'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cropPage() => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12.5, 12, 12.5, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: UploadRoundButton(
                  label: '닫기',
                  icon: FeedGlyph.close,
                  onTap: _leave,
                  background: _tool,
                  iconSize: 20,
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) {
                  final stage = Size(min(_stage.width, box.maxWidth - 13), min(_stage.height, box.maxHeight));
                  final size = applyBoxFit(BoxFit.contain, Size(_ratio.value, 1), stage).destination;
                  return Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox.fromSize(
                      size: stage,
                      child: Center(
                        child: CropView(
                          // 사진을 바꾸거나 비율, 칸의 크기가 달라지면 새로 만든다
                          key: ValueKey((_photos[_index].bytes, size)),
                          photo: _photos[_index],
                          size: size,
                          // 움직이는 동안 화면은 자르는 칸이 스스로 그린다
                          onCrop: (crop) => _photos = [
                            for (final (index, photo) in _photos.indexed)
                              index == _index ? photo.withCrop(crop) : photo,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18.5),
              child: Row(
                spacing: 7,
                children: [
                  for (final (ratio, label, icon) in _ratios)
                    _ToolTile(label: label, icon: icon, isOn: ratio == _ratio, onTap: () => _setRatio(ratio)),
                  if (_photos.length > 1) _ToolTile(label: '사진 빼기', icon: FeedGlyph.trash, isOn: null, onTap: _remove),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17.5, 27, 17.5, 6),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 6,
                        children: [
                          for (final (index, photo) in _photos.indexed) _smallPhoto(index, photo),
                          if (_photos.length < maxFeedPhotos)
                            IconButton(
                              tooltip: '사진 더 넣기',
                              onPressed: _add,
                              style: IconButton.styleFrom(
                                fixedSize: _thumb,
                                minimumSize: Size.zero,
                                padding: EdgeInsets.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: _tool,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              ),
                              icon: const LineIcon(FeedGlyph.plus, size: 14, color: AppColors.onSolid),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  FilledButton(
                    onPressed: () => setState(() => _isWriting = true),
                    style: FilledButton.styleFrom(
                      backgroundColor: FeedTone.go,
                      minimumSize: const Size(62, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const StadiumBorder(),
                      textStyle: FeedText.s12.strong,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Text('다음'),
                        LineIcon(FeedGlyph.go, size: 14, color: AppColors.onSolid, strokeWidth: 2.4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _smallPhoto(int index, PhotoDraft photo) => Semantics(
    button: true,
    selected: index == _index,
    label: '${index + 1}번째 사진 자르기',
    child: GestureDetector(
      onTap: () => setState(() => _index = index),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: index == _index ? Border.all(color: AppColors.onSolid, width: 2) : null,
        ),
        child: PhotoThumb(photo, ratio: _ratio, size: _thumb.width, height: _thumb.height, radius: 6),
      ),
    ),
  );
}

/// 어두운 화면의 도구 바탕.
const _tool = Color(0xFF1F1F1F);

const _ratios = [
  (FeedRatio.portrait, '세로 4:5', 'M6 3h12v18H6z'),
  (FeedRatio.square, '정사각형', 'M4 4h16v16H4z'),
  (FeedRatio.landscape, '가로 5:4', 'M3 6h18v12H3z'),
];

/// 사진 아래의 도구 하나. 고르는 도구가 아니면 [isOn]이 null이다.
class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.label, required this.icon, required this.isOn, required this.onTap});

  final String label;
  final String icon;
  final bool? isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPicked = isOn ?? false, color = isPicked ? FeedTone.ink : AppColors.onSolid;
    return Semantics(
      button: true,
      selected: isOn,
      child: Material(
        color: isPicked ? AppColors.onSolid : _tool,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 54, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LineIcon(icon, size: 18, color: color),
                  Text(
                    label,
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                    style: FeedText.s12.copyWith(fontSize: 10, height: 1.4, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 올린 글의 내용과 보일 사람을 고친다. 사진은 바꿀 수 없다.
class FeedEditPage extends ConsumerWidget {
  const FeedEditPage({super.key, required this.id});

  final String id;

  static Widget _frame(Widget body) => BackScaffold(title: '고치기', body: body);

  @override
  Widget build(BuildContext context, WidgetRef ref) => CommunityGate(
    frame: _frame,
    builder: (_) {
      final async = ref.watch(feedPostProvider(id));
      final post = ref.watch(feedPostsProvider.select((posts) => posts[id]));
      if (post == null) {
        return _frame(
          PendingView(async: async, failed: '사진을 불러오지 못했어요', onRetry: () => ref.invalidate(feedPostProvider(id))),
        );
      }
      return post.mine ? _EditForm(post) : _frame(const MessageView(message: '내가 올린 사진만 고칠 수 있어요'));
    },
  );
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm(this.post);

  final FeedPost post;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

typedef _EditDraft = ({String content, FeedAudience audience});

class _EditFormState extends ConsumerState<_EditForm> with KeepsDraft<_EditForm, _EditDraft> {
  late final _content = TextEditingController(text: widget.post.content);
  late FeedAudience _audience = widget.post.audience;
  bool _busy = false;

  @override
  String get draftName => '피드 ${widget.post.id}';

  @override
  _EditDraft get draft => (content: _content.text, audience: _audience);

  @override
  set draft(_EditDraft kept) {
    _content.text = kept.content;
    _audience = kept.audience;
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final id = widget.post.id;
    final content = _content.text.trim();
    final done = await attempt(context, () => ref.read(feedRepositoryProvider).updatePost(id, content, _audience));
    if (!mounted) return;
    if (!done) return setState(() => _busy = false);
    ref.read(feedPostsProvider.notifier).change(id, (post) => post.copyWith(content: content, audience: _audience));
    AppHaptics.success();
    showNotice(context, '고쳤어요');
    context.canPop() ? context.pop() : context.go('/community/feed/$id');
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '고치기',
    actions: [
      TextButton(
        onPressed: _busy ? null : _save,
        style: TextButton.styleFrom(foregroundColor: FeedTone.link, textStyle: FeedText.s16.strong),
        child: Text(_busy ? '올리고 있어요' : '올리기'),
      ),
      const SizedBox(width: AppSpace.s8),
    ],
    body: LeaveGuard(
      isChanged: () => _content.text != widget.post.content || _audience != widget.post.audience,
      child: _WriteBody(
        photos: [
          for (final path in widget.post.photos)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: _previewHeight * widget.post.ratio.value,
                height: _previewHeight,
                child: FeedPhoto(path, label: '', small: true),
              ),
            ),
        ],
        content: _content,
        isOfficial: widget.post.author.official != null,
        audience: _audience,
        onAudience: (audience) => setState(() => _audience = audience),
      ),
    ),
  );
}

/// 사진, 글, 보일 사람. 새 글([isNew])과 고치기가 함께 쓴다.
class _WriteBody extends ConsumerWidget {
  const _WriteBody({
    required this.photos,
    required this.content,
    required this.audience,
    required this.onAudience,
    required this.isOfficial,
    this.isNew = false,
    this.writer,
    this.onNews,
  });

  final List<Widget> photos;
  final TextEditingController content;
  final FeedAudience audience;
  final ValueChanged<FeedAudience> onAudience;

  /// 단체의 이름으로 올린 것은 모두에게 보여서 보일 사람을 고르지 않는다.
  final bool isOfficial;
  final bool isNew;

  /// 누구 이름으로 올리는지 고르는 줄. 올린 글을 고칠 때는 바꿀 수 없어 null이다.
  final Widget? writer;

  /// 학생 소식을 올리는 화면으로 간다.
  final VoidCallback? onNews;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 창을 열기 전에 미리 받아 둔다
    ref.watch(friendCountProvider);
    return LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 한두 장이면 가운데에, 많으면 옆으로 민다
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth - 32),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: AppSpace.s8, children: photos),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17.5, 6, 17.5, AppSpace.s12),
              child: TextField(
                controller: content,
                maxLength: _maxContent,
                minLines: 4,
                maxLines: null,
                // iOS의 여러 줄 칸에는 자판을 닫는 키가 없어 칸 밖을 누르면 닫는다
                onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                style: FeedText.s14,
                cursorColor: FeedTone.go,
                decoration: InputDecoration(
                  hintText: '문구 추가...',
                  hintStyle: FeedText.s14.tint(FeedTone.sub),
                  counterText: '',
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                ),
              ),
            ),
            if (writer case final writer?) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: writer),
            if (isOfficial)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, AppSpace.s12, 16, AppSpace.s8),
                child: Text(
                  keepWords(
                    isNew
                        ? '공식 계정의 글은 모든 학생이 볼 수 있어요. 누가 올렸는지는 같은 단체의 운영자만 알 수 있고 다른 학생에게는 보이지 않아요.'
                        : '공식 계정의 글은 모든 학생이 볼 수 있어요.',
                  ),
                  style: FeedText.s14.tint(FeedTone.sub),
                ),
              )
            else
              UploadRow(
                icon: audience.icon,
                title: '보일 사람',
                value: audience.label,
                onTap: () async {
                  final picked = await pickAudience(context, ref, audience);
                  if (picked != null) onAudience(picked);
                },
              ),
            if (onNews case final onNews?)
              UploadRow(
                icon: newsPath,
                title: '기간과 장소가 있는 행사예요?',
                about: keepWords('학생 소식에 올리면 날짜에 맞춰 찾을 수 있어요. 바로 보이지 않고 확인한 뒤에 올라가요.'),
                onTap: onNews,
              ),
            if (isNew)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, AppSpace.s8, 16, AppSpace.s16),
                child: Text('사진에 담긴 위치 정보는 지우고 올려요.', style: FeedText.s12),
              ),
          ],
        ),
      ),
    );
  }
}
