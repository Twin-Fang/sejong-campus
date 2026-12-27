import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/writer_picker.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../photo_tools.dart';
import '../providers/upload_provider.dart';
import '../start_upload.dart';
import '../feed_tone.dart';
import '../story_style.dart';
import '../widgets/story_picture.dart';
import '../widgets/upload_parts.dart';

// 서버 StoryCreateRequest의 @Size와 맞춘다
const _maxContent = 100;

/// 스토리에 올리기: 사진 한 장에 한마디를 적는다.
class StoryFormPage extends StatelessWidget {
  const StoryFormPage({super.key, required this.picked});

  /// 주소로 바로 열었으면 사진이 없다.
  final PickedUpload picked;

  @override
  Widget build(BuildContext context) => CommunityGate(
    frame: (body) => BackScaffold(title: '스토리에 올리기', body: body),
    builder: (_) => _Form(picked),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.picked);

  final PickedUpload picked;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

typedef _Draft = ({PhotoDraft? photo, String content, OfficialAccount? account});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late PhotoDraft? _photo = widget.picked.photos.firstOrNull;
  final _content = TextEditingController();
  late FeedAudience _audience = ref.read(appSettingsProvider).friendsOnly(story: true)
      ? FeedAudience.friends
      : FeedAudience.all;

  /// 누구 이름으로 올릴지. 처음은 늘 내 이름(null)이고, 단체의 프로필에서 왔을 때만 그 단체다.
  late OfficialAccount? _account = widget.picked.account;
  bool _checking = false;

  @override
  String get draftName => '스토리 올리기';

  @override
  _Draft get draft => (photo: _photo, content: _content.text, account: _account);

  @override
  set draft(_Draft kept) {
    _photo = kept.photo;
    _content.text = kept.content;
    _account = kept.account;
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

  void _setAudience(FeedAudience audience) {
    AppHaptics.select();
    setState(() => _audience = audience);
    ref.read(appSettingsProvider).setFriendsOnly(audience == FeedAudience.friends, story: true).ignore();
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

  /// 단체의 이름이면 한 번 더 묻고, 그사이 빠졌거나 멈췄으면 올리지 않는다. 내 이름으로 저절로 바꾸지 않는다.
  Future<void> _submit() async {
    final account = _account;
    if (account == null) return _send();
    if (!await confirmAsAccount(context, account, story: true) || !mounted) return;
    setState(() => _checking = true);
    final writable = await checkWritable(context, ref, account);
    if (!mounted) return;
    setState(() => _checking = false);
    if (writable == null) return;
    if (writable) return _send();
    if (await askToWriteAsMe(context, account) && mounted) setState(() => _account = null);
  }

  void _send() {
    AppHaptics.success();
    ref.read(uploadProvider(true).notifier).start((
      photos: [_photo!],
      content: _content.text,
      ratio: null,
      audience: _audience,
      account: _account,
    )).ignore();
    // 올라가는 것은 피드의 내 스토리 줄에서 보인다
    context.go(CommunityTab.feed.path);
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    if (photo == null) {
      return BackScaffold(
        title: '스토리에 올리기',
        body: MessageView(message: '올릴 사진을 먼저 골라 주세요.', actionLabel: '사진 고르기', onAction: _pick),
      );
    }
    final account = _account;
    // 맡은 단체가 있으면 누구 이름으로 올리는지 버튼에도 적는다
    final hasAccounts = account != null || ref.watch(writableOfficialsProvider).isNotEmpty;
    final full = MediaQuery.sizeOf(context), top = MediaQuery.viewPaddingOf(context).top;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: false,
          body: Padding(
            padding: EdgeInsets.only(top: top),
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, box) {
                      final height = min(box.maxWidth * 16 / 9, box.maxHeight);
                      // 사진 아래의 버튼들을 뺀 만큼만 키보드 위로 올린다
                      final covered = keyboard - (full.height - top - height);
                      return Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(height: height, child: _picture(photo, max(0, covered))),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  // 키보드가 떠도 사진의 자리가 바뀌지 않는다
                  maintainBottomViewPadding: true,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(9.5, 11, 11.5, AppSpace.s4),
                    // 큰 글자에서도 사진이 보일 자리를 남긴다
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpace.s8,
                        children: [
                          if (hasAccounts)
                            WriterRow(
                              selected: account,
                              onChanged: (account) => setState(() => _account = account),
                              isDark: true,
                            ),
                          _shareRow(account),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _picture(PhotoDraft photo, double lift) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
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
          top: 12,
          left: 11.5,
          child: UploadRoundButton(label: '닫기', icon: FeedGlyph.close, onTap: _leave, iconSize: 20),
        ),
        // 꾸미기 도구(#1138)는 이 층의 오른쪽 위에 둔다
        Positioned(
          left: AppSpace.s20,
          right: AppSpace.s20,
          bottom: lift + AppSpace.s12,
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
  );

  /// 누구에게 보일지와 올리기 단추. 공식 계정의 스토리는 모두에게 보여서 고르지 않는다.
  Widget _shareRow(OfficialAccount? account) => Row(
    spacing: 6,
    children: [
      if (account != null)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
            child: Text('모두에게 보여요', style: FeedText.s14.strong.tint(AppColors.onSolid)),
          ),
        )
      else
        for (final audience in FeedAudience.values)
          Expanded(
            child: _AudiencePill(
              audience: audience,
              isPicked: audience == _audience,
              onTap: () => _setAudience(audience),
            ),
          ),
      UploadRoundButton(
        label: account == null ? '스토리에 올리기' : '${account.name} 스토리에 올리기',
        icon: FeedGlyph.go,
        onTap: _checking ? null : _submit,
        background: FeedTone.go,
      ),
    ],
  );
}

/// "모두"와 "친구에게만" 가운데 하나. 고른 것은 흰 테두리를 두른다.
class _AudiencePill extends StatelessWidget {
  const _AudiencePill({required this.audience, required this.isPicked, required this.onTap});

  final FeedAudience audience;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isPicked,
    child: Material(
      color: const Color(0xFF2F2F31),
      shape: StadiumBorder(side: isPicked ? const BorderSide(color: AppColors.onSolid, width: 1.5) : BorderSide.none),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 45),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpace.s6,
            children: [
              LineIcon(audience.icon, size: 20, color: AppColors.onSolid),
              Flexible(child: Text(audience.label, style: FeedText.s12.strong.tint(AppColors.onSolid))),
            ],
          ),
        ),
      ),
    ),
  );
}
