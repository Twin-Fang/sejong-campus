import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_image_field.dart';
import '../widgets/club_parts.dart';
import '../widgets/managed_club_view.dart';

class ClubIntroductionPage extends StatelessWidget {
  const ClubIntroductionPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => ManagedClubView(
    id: id,
    title: '소개 고치기',
    builder: (club) => _IntroductionForm(club: club),
  );
}

class _IntroductionForm extends ConsumerStatefulWidget {
  const _IntroductionForm({required this.club});

  final Club club;

  @override
  ConsumerState<_IntroductionForm> createState() => _IntroductionFormState();
}

class _IntroductionFormState extends ConsumerState<_IntroductionForm>
    with KeepsDraft<_IntroductionForm, Map<String, Object?>>, ClubDraft<_IntroductionForm> {
  late final _summary = TextEditingController(text: widget.club.basics.summary);
  late final _description = TextEditingController(text: widget.club.description);
  late final _meeting = TextEditingController(text: widget.club.meeting);
  late final _fee = TextEditingController(text: widget.club.fee);
  late final _channelUrl = TextEditingController(text: widget.club.channelUrl);
  late final _logo = ClubImageController(widget.club.basics.logo);

  Map<String, TextEditingController> get _fields => {
    'summary': _summary,
    'description': _description,
    'meeting': _meeting,
    'fee': _fee,
    'channelUrl': _channelUrl,
  };

  @override
  void initState() {
    super.initState();
    _logo.addListener(redraw);
  }

  @override
  String get draftName => 'club-introduction ${widget.club.basics.id}';

  @override
  Map<String, Object?> get draft => {
    for (final MapEntry(:key, :value) in _fields.entries) key: value.text,
    'logo': [_logo.current?.id, _logo.picked?.name],
  };

  // 새로 고른 로고는 기기의 파일이라 남기지 않는다
  @override
  set draft(Map<String, Object?> kept) {
    for (final MapEntry(:key, :value) in _fields.entries) {
      value.text = kept[key]! as String;
    }
  }

  bool get _isLinkWrong {
    final link = _channelUrl.text.trim();
    return link.isNotEmpty && !link.startsWith('https://');
  }

  @override
  void dispose() {
    for (final controller in <ChangeNotifier>[..._fields.values, _logo]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<String?> _send() async {
    final id = widget.club.basics.id, repository = ref.read(clubRepositoryProvider);
    final logoId = await _logo.resolve((image) => repository.uploadLogo(image.name, image.bytes));
    await repository.introduce(
      id,
      ClubIntroductionDraft(
        summary: _summary.text.trim(),
        description: _description.text.trim(),
        meeting: _meeting.text.trim(),
        fee: _fee.text.trim(),
        channelUrl: _channelUrl.text.trim(),
        logoId: logoId,
      ),
    );
    refreshClub(ref, id);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ClubForm(
      title: '소개 고치기',
      submitLabel: '소개 저장하기',
      doneMessage: '소개를 저장했어요',
      isDirty: isDirty,
      isReady: _summary.text.trim().isNotEmpty && !_isLinkWrong,
      onSubmit: _send,
      children: [
        ClubImageField(label: '로고', controller: _logo),
        AppTextField(label: '한 줄 소개', controller: _summary, maxLength: 60, onChanged: redraw),
        ClubTextArea(label: '자세한 소개', controller: _description, maxLength: 2000, onChanged: redraw),
        AppTextField(label: '모임', hint: '매주 수요일 저녁 7시', controller: _meeting, maxLength: 60, onChanged: redraw),
        AppTextField(label: '회비', hint: '한 학기 2만 원', controller: _fee, maxLength: 60, onChanged: redraw),
        AppTextField(
          label: '공식 채널 주소',
          hint: 'https://',
          controller: _channelUrl,
          maxLength: 500,
          keyboardType: TextInputType.url,
          onChanged: redraw,
        ),
        if (_isLinkWrong)
          const ClubFieldError('https://로 시작하는 주소를 적어 주세요.')
        else
          const ClubNote('개인 전화번호 대신 동아리 공식 채널을 적어 주세요. 소개는 누구나 볼 수 있어요.'),
      ],
    );
  }
}
