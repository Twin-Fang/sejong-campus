import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/pending_view.dart';
import '../../../community/presentation/widgets/write_buttons.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/feed_post.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../photo_tools.dart';
import '../providers/feed_data_providers.dart';
import '../providers/upload_provider.dart';
import '../start_upload.dart';
import '../widgets/audience_picker.dart';
import '../widgets/crop_view.dart';
import '../widgets/feed_photo.dart';
import '../widgets/photo_thumb.dart';

// 서버 FeedPostCreateRequest의 @Size와 맞춘다
const _maxContent = 2000;

const _thumbSize = 64.0;

/// 피드에 올리기: 고른 사진을 자르고, 글과 보일 사람을 정한다.
class FeedFormPage extends StatelessWidget {
  const FeedFormPage({super.key, required this.photos});

  /// 주소로 바로 열었으면 비어 있다.
  final List<PhotoDraft> photos;

  @override
  Widget build(BuildContext context) => CommunityGate(
    frame: (body) => BackScaffold(title: '피드에 올리기', body: body),
    builder: (_) => _Form(photos),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.photos);

  final List<PhotoDraft> photos;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({List<PhotoDraft> photos, FeedRatio ratio, String content, FeedAudience audience, bool isWriting});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late List<PhotoDraft> _photos = widget.photos;
  int _index = 0;
  FeedRatio _ratio = FeedRatio.portrait;
  bool _isWriting = false;
  final _content = TextEditingController();
  late FeedAudience _audience = ref.read(appSettingsProvider).friendsOnly(story: false)
      ? FeedAudience.friends
      : FeedAudience.all;

  @override
  String get draftName => '피드 올리기';

  @override
  _Draft get draft =>
      (photos: _photos, ratio: _ratio, content: _content.text, audience: _audience, isWriting: _isWriting);

  @override
  set draft(_Draft kept) {
    _photos = kept.photos;
    _ratio = kept.ratio;
    _content.text = kept.content;
    _audience = kept.audience;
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

  void _send() {
    AppHaptics.success();
    ref.read(uploadProvider(false).notifier).start((
      photos: _photos,
      content: _content.text,
      ratio: _ratio,
      audience: _audience,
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
    if (_isWriting) {
      return BackScaffold(
        title: '피드에 올리기',
        onBack: () => setState(() => _isWriting = false),
        actions: [
          SubmitButton(busy: false, onPressed: _send),
          const SizedBox(width: AppSpace.s16),
        ],
        body: _WriteBody(
          photos: [for (final photo in _photos) PhotoThumb(photo, ratio: _ratio, size: _thumbSize)],
          content: _content,
          audience: _audience,
          onAudience: (audience) {
            setState(() => _audience = audience);
            ref.read(appSettingsProvider).setFriendsOnly(audience == FeedAudience.friends, story: false).ignore();
          },
          note: '사진에 담긴 위치 정보는 지우고 올려요.',
        ),
      );
    }
    return BackScaffold(
      title: '자르기',
      onBack: _leave,
      actions: [
        if (_photos.length > 1) TextButton(onPressed: _remove, child: const Text('이 사진 빼기')),
        const SizedBox(width: AppSpace.s8),
      ],
      body: _cropBody(),
    );
  }

  Widget _cropBody() {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) {
              final size = applyBoxFit(BoxFit.contain, Size(_ratio.value, 1), box.biggest).destination;
              return Center(
                child: CropView(
                  // 사진을 바꾸거나 비율, 칸의 크기가 달라지면 새로 만든다
                  key: ValueKey((_photos[_index].bytes, size)),
                  photo: _photos[_index],
                  size: size,
                  // 움직이는 동안 화면은 자르는 칸이 스스로 그린다
                  onCrop: (crop) => _photos = [
                    for (final (index, photo) in _photos.indexed) index == _index ? photo.withCrop(crop) : photo,
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: AppLineTabs(
            options: const [
              (FeedRatio.portrait, '세로 4:5'),
              (FeedRatio.square, '정사각형'),
              (FeedRatio.landscape, '가로 5:4'),
            ],
            selected: _ratio,
            onSelect: _setRatio,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
          child: Row(
            spacing: AppSpace.s8,
            children: [
              for (final (index, photo) in _photos.indexed)
                Semantics(
                  button: true,
                  selected: index == _index,
                  label: '${index + 1}번째 사진 자르기',
                  child: GestureDetector(
                    onTap: () => setState(() => _index = index),
                    child: Container(
                      padding: const EdgeInsets.all(AppSize.selectedStroke),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.r3 + AppSize.selectedStroke),
                        border: Border.all(color: index == _index ? colors.fgBrand : Colors.transparent, width: 2),
                      ),
                      child: PhotoThumb(photo, ratio: _ratio, size: _thumbSize),
                    ),
                  ),
                ),
              if (_photos.length < maxFeedPhotos)
                IconButton(
                  tooltip: '사진 더 넣기',
                  onPressed: _add,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(_thumbSize),
                    backgroundColor: colors.bgNeutralWeak,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
                  ),
                  icon: LineIcon(plusPath, color: colors.fgSubtle),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: '글 쓰러 가기', onPressed: () => setState(() => _isWriting = true)),
        ),
      ],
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
      SubmitButton(busy: _busy, onPressed: _busy ? null : _save),
      const SizedBox(width: AppSpace.s16),
    ],
    body: _WriteBody(
      photos: [
        for (final path in widget.post.photos)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r3),
            child: SizedBox.square(
              dimension: _thumbSize,
              child: FeedPhoto(path, label: '', small: true),
            ),
          ),
      ],
      content: _content,
      audience: _audience,
      onAudience: (audience) => setState(() => _audience = audience),
    ),
  );
}

/// 작은 사진들, 글, 보일 사람.
class _WriteBody extends StatelessWidget {
  const _WriteBody({
    required this.photos,
    required this.content,
    required this.audience,
    required this.onAudience,
    this.note,
  });

  final List<Widget> photos;
  final TextEditingController content;
  final FeedAudience audience;
  final ValueChanged<FeedAudience> onAudience;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.bodyLarge?.copyWith(height: 1.6, fontWeight: AppFont.regular);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
            child: Row(spacing: AppSpace.s8, children: photos),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: TextField(
              controller: content,
              maxLength: _maxContent,
              minLines: 5,
              maxLines: null,
              // iOS의 여러 줄 칸에는 자판을 닫는 키가 없어 칸 밖을 누르면 닫는다
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              style: style,
              decoration: InputDecoration(
                hintText: '사진에 담긴 이야기를 적어 보세요',
                hintStyle: style?.copyWith(color: context.colors.fgSubtle),
                counterText: '',
                border: InputBorder.none,
              ),
            ),
          ),
          const SectionGap(),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: [
                Semantics(header: true, child: Text('누구에게 보여 줄까요?', style: textTheme.titleLarge)),
                AudiencePicker(selected: audience, onSelect: onAudience),
                if (note case final note?) Text(keepWords(note), style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
