import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../photo_tools.dart';
import '../providers/feed_data_providers.dart';
import '../providers/upload_provider.dart';
import '../story_style.dart';
import '../widgets/story_picture.dart';

// 서버 StoryCreateRequest의 @Size와 맞춘다
const _maxContent = 100;

/// 스토리에 올리기: 사진 한 장에 한마디를 적는다.
class StoryFormPage extends StatelessWidget {
  const StoryFormPage({super.key, required this.photo});

  /// 주소로 바로 열었으면 null이다.
  final PhotoDraft? photo;

  @override
  Widget build(BuildContext context) => CommunityGate(
    frame: (body) => BackScaffold(title: '스토리에 올리기', body: body),
    builder: (_) => _Form(photo),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.photo);

  final PhotoDraft? photo;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({PhotoDraft? photo, String content});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late PhotoDraft? _photo = widget.photo;
  final _content = TextEditingController();
  late FeedAudience _audience = ref.read(appSettingsProvider).friendsOnly(story: true)
      ? FeedAudience.friends
      : FeedAudience.all;

  @override
  String get draftName => '스토리 올리기';

  @override
  _Draft get draft => (photo: _photo, content: _content.text);

  @override
  set draft(_Draft kept) {
    _photo = kept.photo;
    _content.text = kept.content;
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final photos = await pickPhotoDrafts(context, max: 1);
    if (mounted && photos.isNotEmpty) setState(() => _photo = photos.single);
  }

  Future<void> _pickAudience() async {
    final friends = ref.read(friendCountProvider).value;
    final picked = await showChoiceSheet(
      context,
      title: '누구에게 보여 줄까요?',
      selected: _audience,
      choices: [
        for (final audience in FeedAudience.values)
          (value: audience, label: audience.label, detail: audience.detail(friends)),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() => _audience = picked);
    ref.read(appSettingsProvider).setFriendsOnly(picked == FeedAudience.friends, story: true).ignore();
  }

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
    ref.read(uploadProvider(true).notifier).start((
      photos: [_photo!],
      content: _content.text,
      ratio: null,
      audience: _audience,
    )).ignore();
    // 올라가는 것은 피드의 내 스토리 줄에서 보인다
    context.go(CommunityTab.feed.path);
  }

  @override
  Widget build(BuildContext context) {
    // 바꾸기를 누르기 전에 미리 받아 둔다
    ref.watch(friendCountProvider);
    final photo = _photo;
    if (photo == null) {
      return BackScaffold(
        title: '스토리에 올리기',
        body: MessageView(message: '올릴 사진을 먼저 골라 주세요.', actionLabel: '사진 고르기', onAction: _pick),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: Scaffold(
          backgroundColor: storyBackground,
          resizeToAvoidBottomInset: false,
          body: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.r4)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                        child: ColoredBox(
                          color: Colors.black,
                          child: StoryPicture(photo.bytes, key: ValueKey(photo.bytes)),
                        ),
                      ),
                      const StoryShade(),
                      Positioned(
                        top: MediaQuery.paddingOf(context).top + AppSpace.s4,
                        left: AppSpace.s8,
                        child: IconButton(
                          tooltip: '닫기',
                          onPressed: _leave,
                          icon: const LineIcon(closePath, size: 26, color: AppColors.onSolid, strokeWidth: 2.6),
                        ),
                      ),
                      Positioned(
                        left: AppSpace.s20,
                        right: AppSpace.s20,
                        // 사진 아래의 버튼들을 뺀 만큼만 키보드 위로 올린다
                        bottom: keyboard == 0 ? AppSpace.s12 : (keyboard - _footerOf(context)).clamp(AppSpace.s12, 600),
                        child: TextField(
                          controller: _content,
                          maxLength: _maxContent,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.done,
                          style: storyTextStyle,
                          cursorColor: AppColors.onSolid,
                          decoration: InputDecoration(
                            hintText: '한마디를 적어 보세요',
                            hintStyle: storyTextStyle.copyWith(color: AppColors.onSolid.withValues(alpha: .8)),
                            counterText: '',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                // 키보드가 떠도 사진의 자리가 바뀌지 않는다
                maintainBottomViewPadding: true,
                child: Padding(
                  key: _footer,
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
                  child: Column(
                    children: [
                      Row(
                        spacing: AppSpace.s10,
                        children: [
                          LineIcon(_audience.icon, color: AppColors.onSolid, strokeWidth: 2.2),
                          Expanded(
                            child: Text(
                              _audience == FeedAudience.all ? '모두에게 보여요' : '친구에게만 보여요',
                              style: textTheme.bodyLarge?.copyWith(color: AppColors.onSolid),
                            ),
                          ),
                          TextButton(
                            onPressed: _pickAudience,
                            style: TextButton.styleFrom(foregroundColor: AppColors.onSolid),
                            child: const Text('바꾸기', semanticsLabel: '보일 사람 바꾸기'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.s8),
                      AppButton(label: '스토리에 올리기', onPressed: _send),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  final _footer = GlobalKey();

  double _footerOf(BuildContext context) =>
      ((_footer.currentContext?.findRenderObject() as RenderBox?)?.size.height ?? 0) +
      MediaQuery.viewPaddingOf(context).bottom -
      AppSpace.s12;
}
