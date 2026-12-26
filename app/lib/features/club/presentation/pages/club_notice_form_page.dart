import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club_activity.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_item_view.dart';
import '../widgets/club_parts.dart';

/// 공지 쓰기. [noticeId]를 주면 고친다.
class ClubNoticeFormPage extends StatelessWidget {
  const ClubNoticeFormPage({super.key, required this.id, this.noticeId});

  final String id;
  final String? noticeId;

  @override
  Widget build(BuildContext context) => ClubItemView(
    clubId: id,
    title: noticeId == null ? '공지 쓰기' : '공지 고치기',
    what: '공지를',
    provider: noticeId == null ? null : clubNoticeProvider((clubId: id, id: noticeId!)),
    builder: (old) => _NoticeForm(clubId: id, old: old),
  );
}

class _NoticeForm extends ConsumerStatefulWidget {
  const _NoticeForm({required this.clubId, required this.old});

  final String clubId;
  final ClubNotice? old;

  @override
  ConsumerState<_NoticeForm> createState() => _NoticeFormState();
}

class _NoticeFormState extends ConsumerState<_NoticeForm>
    with KeepsDraft<_NoticeForm, Map<String, Object?>>, ClubDraft<_NoticeForm> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _content = TextEditingController(text: widget.old?.content);

  @override
  String get draftName => 'club-notice ${widget.clubId} ${widget.old?.id}';

  @override
  Map<String, Object?> get draft => {'title': _title.text, 'content': _content.text};

  @override
  set draft(Map<String, Object?> kept) {
    _title.text = kept['title']! as String;
    _content.text = kept['content']! as String;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<String?> _send() async {
    final old = widget.old;
    final id = await ref.read(clubActivityRepositoryProvider).saveNotice(widget.clubId, old?.id, (
      title: _title.text.trim(),
      content: _content.text.trim(),
    ));
    refreshActivity(ref);
    if (old == null) return '/clubs/${widget.clubId}/notices/$id';
    ref.invalidate(clubNoticeProvider((clubId: widget.clubId, id: id)));
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.old == null;
    return ClubForm(
      title: isNew ? '공지 쓰기' : '공지 고치기',
      submitLabel: isNew ? '부원에게 공지 보내기' : '고친 공지 저장하기',
      doneMessage: isNew ? '공지를 보냈어요' : '공지를 고쳤어요',
      isDirty: isDirty,
      isReady: _title.text.trim().isNotEmpty && _content.text.trim().isNotEmpty,
      onSubmit: _send,
      children: [
        ClubNote(isNew ? '부원과 운영진에게만 보이고 알림이 가요.' : '고쳐도 알림을 다시 보내지 않아요.'),
        AppTextField(label: '제목', controller: _title, maxLength: 60, onChanged: redraw),
        ClubTextArea(label: '내용', controller: _content, maxLength: 2000, lines: 8, onChanged: redraw),
      ],
    );
  }
}
