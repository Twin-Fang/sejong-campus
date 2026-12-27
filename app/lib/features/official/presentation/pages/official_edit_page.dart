import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../club/club_providers.dart';
import '../../../club/presentation/widgets/club_fields.dart';
import '../../../club/presentation/widgets/club_form.dart';
import '../../../club/presentation/widgets/club_image_field.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../showcase/presentation/widgets/pick_image.dart';
import '../../domain/entities/official.dart';
import '../../official_providers.dart';
import '../official_labels.dart';
import '../providers/official_data_providers.dart';
import '../widgets/official_logo.dart';
import '../widgets/official_view.dart';

const _title = '로고와 소개 고치기';
const _logoSize = 96.0;

/// 운영자가 로고와 소개를 고친다. 동아리는 동아리 화면에서 고친다.
class OfficialEditPage extends StatelessWidget {
  const OfficialEditPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => OfficialView(
    id: id,
    title: _title,
    builder: (account) => account.role != null && account.open && !account.isClub
        ? _EditForm(account)
        : BackScaffold(
            title: _title,
            body: MessageView(message: account.isClub ? '동아리의 로고와 소개는 동아리 화면에서 바꿔 주세요.' : '이 단체를 맡은 학생만 고칠 수 있어요.'),
          ),
  );
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm(this.account);

  final OfficialProfile account;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm>
    with KeepsDraft<_EditForm, Map<String, Object?>>, ClubDraft<_EditForm> {
  late final _introduction = TextEditingController(text: widget.account.introduction);
  final _logo = ClubImageController(null);

  @override
  String get draftName => 'official ${widget.account.id}';

  @override
  Map<String, Object?> get draft => {'introduction': _introduction.text, 'logo': _logo.picked?.name};

  // 새로 고른 로고는 기기의 파일이라 남기지 않는다
  @override
  set draft(Map<String, Object?> kept) => _introduction.text = kept['introduction']! as String;

  @override
  void dispose() {
    _introduction.dispose();
    _logo.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final image = await pickImage(context);
    if (image != null && mounted) setState(() => _logo.change(image));
  }

  Future<String?> _send() async {
    final container = ProviderScope.containerOf(context), clubs = ref.read(clubRepositoryProvider);
    final logoId = await _logo.resolve((image) => clubs.uploadLogo(image.name, image.bytes));
    await ref.read(officialRepositoryProvider).update(widget.account.id, _introduction.text.trim(), logoId);
    refreshOfficial(container);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final OfficialProfile(:id, :name, :logoUrl) = widget.account;
    final picked = _logo.picked;
    return ClubForm(
      title: _title,
      submitLabel: '저장하기',
      doneMessage: '고쳤어요',
      fallback: accountPath(id),
      isDirty: isDirty,
      isReady: isDirty,
      onSubmit: _send,
      children: [
        const ClubNote('이름을 바꾸려면 문의해 주세요.'),
        Row(
          spacing: AppSpace.s16,
          children: [
            Semantics(
              image: true,
              label: '지금 로고',
              child: picked == null
                  ? OfficialLogo(name: name, url: logoUrl, size: _logoSize)
                  : ClipOval(
                      child: Image.memory(picked.bytes, width: _logoSize, height: _logoSize, fit: BoxFit.cover),
                    ),
            ),
            Flexible(
              child: AppButton(label: '로고 고르기', neutral: true, compact: true, onPressed: _pick),
            ),
          ],
        ),
        ClubTextArea(
          label: '소개',
          hint: '어떤 일을 하는 단체인지 적어 보세요',
          controller: _introduction,
          maxLength: 150,
          lines: 4,
          onChanged: redraw,
        ),
      ],
    );
  }
}
