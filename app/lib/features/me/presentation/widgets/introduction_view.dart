import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/domain/entities/introduction.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../auth/presentation/widgets/avatar_sheet.dart';
import '../providers/me_open_provider.dart';
import 'detail_layout.dart';

/// 프로필 꾸미기: 사진과 캐릭터, 한 줄 소개, 자기소개, 링크, 공개 여부.
class IntroductionView extends ConsumerStatefulWidget {
  const IntroductionView({super.key, required this.me});

  final Me me;

  @override
  ConsumerState<IntroductionView> createState() => _IntroductionViewState();
}

typedef _Draft = ({String headline, String about, Map<ProfileLink, String> links, bool published});

class _IntroductionViewState extends ConsumerState<IntroductionView> with KeepsDraft<IntroductionView, _Draft> {
  late final Introduction _initial = widget.me.introduction ?? const Introduction();
  late final _headline = TextEditingController(text: _initial.headline);
  late final _about = TextEditingController(text: _initial.about);
  late final _links = {for (final link in ProfileLink.values) link: TextEditingController(text: _initial.links[link])};
  late bool _published = _initial.published;
  bool _busy = false;
  // 닫힐 때는 ref를 쓸 수 없어 미리 읽어 둔다
  late final MeOpenNotifier _open;

  bool _isChanged() {
    final saved = widget.me.introduction ?? const Introduction();
    return _headline.text.trim() != saved.headline ||
        _about.text.trim() != saved.about ||
        _published != saved.published ||
        _links.entries.any((link) => link.value.text.trim() != (saved.links[link.key] ?? ''));
  }

  @override
  void initState() {
    super.initState();
    _open = ref.read(meOpenProvider.notifier)..isChanged = _isChanged;
  }

  @override
  String get draftName => '프로필';

  @override
  _Draft get draft => (
    headline: _headline.text,
    about: _about.text,
    links: {for (final MapEntry(:key, :value) in _links.entries) key: value.text},
    published: _published,
  );

  @override
  set draft(_Draft kept) {
    _headline.text = kept.headline;
    _about.text = kept.about;
    kept.links.forEach((link, url) => _links[link]!.text = url);
    _published = kept.published;
  }

  @override
  void dispose() {
    _open.isChanged = null;
    for (final controller in [_headline, _about, ..._links.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final links = <ProfileLink, String>{};
    for (final link in ProfileLink.values) {
      final url = link.toUrl(_links[link]!.text);
      if (url == null) {
        AppHaptics.error();
        showErrorNotice(context, link.error);
        return;
      }
      if (url.isNotEmpty) links[link] = url;
    }
    setState(() => _busy = true);
    final introduction = Introduction(
      headline: _headline.text.trim(),
      about: _about.text.trim(),
      links: links,
      published: _published,
    );
    String message;
    var kind = NoticeKind.done;
    try {
      await ref.read(meProvider.notifier).save((repository) => repository.saveIntroduction(introduction));
      AppHaptics.success();
      message = _published && !widget.me.profileHidden ? '저장했어요. 이제 다른 학생이 볼 수 있어요.' : '저장했어요. 지금은 나만 볼 수 있어요.';
      // 아이디만 적었어도 저장한 주소를 보인다
      if (mounted) {
        for (final MapEntry(key: link, value: controller) in _links.entries) {
          controller.text = links[link] ?? '';
        }
      }
    } catch (error) {
      AppHaptics.error();
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showNotice(context, message, kind: kind);
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final previewable = (me.introduction?.published ?? false) && !me.profileHidden;
    return DetailLayout(
      // 하단 탭의 검색 단추가 화면 아래 가운데로 솟아 있어, 미리 보기는 주 버튼 위에 둔다
      footer: [
        if (previewable) AppLinkButton(label: '내 공개 프로필 미리 보기', onPressed: () => context.push('/members/${me.id}')),
        AppButton(label: '저장하기', onPressed: _busy ? null : _save),
      ],
      children: [
        if (me.profileHidden) ...[
          Text(
            '지금은 나만 볼 수 있어요. 내용을 고치면 확인한 뒤 다시 보여 드려요.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand),
          ),
          const SizedBox(height: AppSpace.s16),
        ],
        Center(child: AvatarImage(me.avatar, size: AppSize.avatarLarge)),
        Center(
          child: AppLinkButton(label: '사진이나 캐릭터 바꾸기', onPressed: () => openAvatarSheet(context, loggedIn: true)),
        ),
        const SizedBox(height: AppSpace.s16),
        AppTextField(
          label: '한 줄 소개',
          hint: '어떤 사람인지 한 줄로 알려 주세요',
          controller: _headline,
          maxLength: Introduction.headlineMax,
          textInputAction: TextInputAction.next,
        ),
        _count(_headline, Introduction.headlineMax),
        AppTextField(
          label: '자기소개',
          hint: '해 본 일, 관심 있는 것, 함께하고 싶은 일을 적어 보세요',
          controller: _about,
          maxLength: Introduction.aboutMax,
          minLines: 4,
          maxLines: 10,
          keyboardType: TextInputType.multiline,
        ),
        _count(_about, Introduction.aboutMax),
        for (final link in ProfileLink.values) ...[
          AppTextField(
            label: link.label,
            hint: link.placeholder,
            controller: _links[link],
            maxLength: 300,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpace.s16),
        ],
        AppSwitchRow(
          label: '다른 학생에게 공개하기',
          description:
              '로그인한 학생이 프로필 사진이나 캐릭터, 이름, 입학 연도, 학과, 관심 분야와 위에 적은 내용을 볼 수 있어요. '
              '커뮤니티에서 이름을 공개하고 쓴 글과 댓글에서도 프로필로 올 수 있어요. 전체 학번과 성적은 보이지 않아요.',
          value: _published,
          padding: EdgeInsets.zero,
          onChanged: (value) => setState(() => _published = value),
        ),
      ],
    );
  }

  Widget _count(TextEditingController controller, int max) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s12),
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Text(
        '${controller.text.characters.length}/$max',
        textAlign: TextAlign.end,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}
