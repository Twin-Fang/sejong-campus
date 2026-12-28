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
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/official_logo.dart';
import '../../../official/presentation/widgets/writer_picker.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/story_sticker.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../photo_tools.dart';
import '../providers/upload_provider.dart';
import '../start_upload.dart';
import '../story_art.dart';
import '../story_ask.dart';
import '../widgets/story_editor.dart';
import '../widgets/story_ring.dart';
import '../widgets/upload_parts.dart';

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

typedef _Draft = ({PhotoDraft? photo, StoryArt art, String content, OfficialAccount? account});

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late PhotoDraft? _photo = widget.picked.photos.firstOrNull;
  final _content = TextEditingController();
  late FeedAudience _audience = ref.read(appSettingsProvider).friendsOnly(story: true)
      ? FeedAudience.friends
      : FeedAudience.all;

  /// 누구 이름으로 올릴지. 처음은 늘 내 이름(null)이고, 단체의 프로필에서 왔을 때만 그 단체다.
  late OfficialAccount? _account = widget.picked.account;
  bool _checking = false;

  final _editor = GlobalKey<StoryEditorState>();
  StoryPhoto? _decoded;
  var _art = const StoryArt();

  /// 도구를 쓰거나 얹은 것을 끄는 중이라 올리기 줄을 감춘다.
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  Future<void> _decode() async {
    final photo = _photo;
    if (photo == null) return;
    final decoded = await StoryPhoto.load(photo);
    if (mounted) setState(() => _decoded = decoded);
  }

  @override
  String get draftName => '스토리 올리기';

  @override
  _Draft get draft => (photo: _photo, art: _art, content: _content.text, account: _account);

  @override
  set draft(_Draft kept) {
    _photo = kept.photo;
    _art = kept.art;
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
    if (!mounted || photos.isEmpty) return;
    setState(() => _photo = photos.single);
    await _decode();
  }

  void _setAudience(FeedAudience audience) {
    AppHaptics.select();
    setState(() => _audience = audience);
    ref.read(appSettingsProvider).setFriendsOnly(audience == FeedAudience.friends, story: true).ignore();
  }

  Future<void> _leave() async {
    if ((_content.text.trim().isNotEmpty || !_art.isBlank) &&
        !await showConfirmDialog(
          context,
          title: '올리지 않고 그만둘까요?',
          message: '고른 사진과 꾸민 것이 사라져요.',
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

  /// 꾸민 것을 사진 한 장으로 합쳐 올린다.
  Future<void> _send() async {
    setState(() => _checking = true);
    final photo = await renderStory(_decoded!, _art.flat);
    if (!mounted) return;
    AppHaptics.success();
    ref.read(uploadProvider(true).notifier).start((
      photos: [photo],
      content: _content.text,
      ratio: null,
      audience: _audience,
      account: _account,
      stickers: _art.asks.map(stickerDraftOf).toList(),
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
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !(_editor.currentState?.closeTool() ?? false)) _leave();
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: false,
          body: Padding(
            padding: EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top),
            child: CustomMultiChildLayout(
              delegate: _EditorLayout(),
              children: [
                LayoutId(
                  id: _Part.share,
                  child: _shareBar(account, hasAccounts: hasAccounts),
                ),
                LayoutId(id: _Part.editor, child: _storyEditor(account)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _shareBar(OfficialAccount? account, {required bool hasAccounts}) => Visibility(
    visible: !_isBusy,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: SafeArea(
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
                WriterRow(selected: account, onChanged: (account) => setState(() => _account = account), isDark: true),
              _shareRow(account),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _storyEditor(OfficialAccount? account) => StoryEditor(
    key: _editor,
    photo: _decoded,
    art: _art,
    onArt: (art) => setState(() => _art = art),
    onBusy: (isBusy) {
      if (isBusy != _isBusy) setState(() => _isBusy = isBusy);
    },
    onClose: _leave,
    say: _content,
    name: account?.name ?? '내 스토리',
    avatar: ref.watch(meProvider).value?.avatar ?? Avatar.gate,
    officialName: account?.name,
    face: account == null
        ? RoundFace(ref.watch(meProvider).value?.avatar ?? Avatar.gate, size: 32)
        : OfficialLogo(name: account.name, url: account.logoUrl, size: 32),
  );

  bool get _hasMention => _art.asks.any((item) => (item.look as AskLook).type == StickerType.mention);

  /// 누구에게 보일지와 올리기 단추. 공식 계정의 스토리는 모두에게 보여서 고르지 않는다.
  Widget _shareRow(OfficialAccount? account) => Row(
    spacing: 6,
    children: [
      if (account != null)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
            child: Text(
              _hasMention ? '모두에게 보여요. 언급은 빼고 올려요.' : '모두에게 보여요',
              style: FeedText.s14.strong.tint(AppColors.onSolid),
            ),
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
        onTap: _checking || _decoded == null ? null : _submit,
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

enum _Part { share, editor }

/// 올리기 줄을 맨 아래에 두고, 남은 높이에 들어가는 가장 큰 9:16 사진 판을 위에 둔다.
/// 꾸미기는 사진 판의 너비로 화면 아래까지 차지한다. 자판과 도구가 사진 판 아래에도 놓여서다.
class _EditorLayout extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final share = layoutChild(_Part.share, BoxConstraints.tightFor(width: size.width));
    positionChild(_Part.share, Offset(0, size.height - share.height));
    final width = min(size.width, (size.height - share.height) * 9 / 16);
    layoutChild(_Part.editor, BoxConstraints.tight(Size(width, size.height)));
    positionChild(_Part.editor, Offset((size.width - width) / 2, 0));
  }

  @override
  bool shouldRelayout(_EditorLayout old) => false;
}
