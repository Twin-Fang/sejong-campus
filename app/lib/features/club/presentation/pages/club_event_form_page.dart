import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../market/presentation/widgets/form_fields.dart' show WhenField;
import '../../club_providers.dart';
import '../../domain/entities/club_activity.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_item_view.dart';
import '../widgets/club_parts.dart';

/// 행사 만들기. [eventId]를 주면 고친다.
class ClubEventFormPage extends StatelessWidget {
  const ClubEventFormPage({super.key, required this.id, this.eventId});

  final String id;
  final String? eventId;

  @override
  Widget build(BuildContext context) => ClubItemView(
    clubId: id,
    title: eventId == null ? '행사 만들기' : '행사 고치기',
    what: '행사를',
    provider: eventId == null ? null : clubEventProvider((clubId: id, id: eventId!)),
    builder: (old) => _EventForm(clubId: id, old: old),
  );
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({required this.clubId, required this.old});

  final String clubId;
  final ClubEvent? old;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm>
    with KeepsDraft<_EventForm, Map<String, Object?>>, ClubDraft<_EventForm> {
  late final _name = TextEditingController(text: widget.old?.name);
  late final _place = TextEditingController(text: widget.old?.place);
  late final _description = TextEditingController(text: widget.old?.description);
  late DateTime? _startsAt = widget.old?.startsAt;
  late DateTime? _endsAt = widget.old?.endsAt;
  late DateTime? _answerUntil = widget.old?.answerUntil;
  late bool _answerable = widget.old?.answerable ?? true;

  @override
  String get draftName => 'club-event ${widget.clubId} ${widget.old?.id}';

  @override
  Map<String, Object?> get draft => {
    'name': _name.text,
    'place': _place.text,
    'description': _description.text,
    'startsAt': _startsAt?.toIso8601String(),
    'endsAt': _endsAt?.toIso8601String(),
    'answerUntil': _answerUntil?.toIso8601String(),
    'answerable': _answerable,
  };

  @override
  set draft(Map<String, Object?> kept) {
    DateTime? at(String key) => DateTime.tryParse(kept[key] as String? ?? '');
    _name.text = kept['name']! as String;
    _place.text = kept['place']! as String;
    _description.text = kept['description']! as String;
    _startsAt = at('startsAt');
    _endsAt = at('endsAt');
    _answerUntil = at('answerUntil');
    _answerable = kept['answerable']! as bool;
  }

  @override
  void dispose() {
    for (final field in [_name, _place, _description]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<String?> _send() async {
    final old = widget.old;
    final id = await ref.read(clubActivityRepositoryProvider).saveEvent(widget.clubId, old?.id, (
      name: _name.text.trim(),
      place: _place.text.trim(),
      startsAt: _startsAt!,
      endsAt: _endsAt,
      description: _description.text.trim(),
      answerable: _answerable,
      answerUntil: _answerable ? _answerUntil : null,
    ));
    refreshActivity(ref);
    if (old == null) return '/clubs/${widget.clubId}/events/$id';
    ref.invalidate(clubEventProvider((clubId: widget.clubId, id: id)));
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.old == null;
    final startsAt = _startsAt, endsAt = _endsAt, answerUntil = _answerUntil;
    final isEndWrong = startsAt != null && endsAt != null && !endsAt.isAfter(startsAt);
    final isUntilWrong = _answerable && startsAt != null && answerUntil != null && answerUntil.isAfter(startsAt);
    return ClubForm(
      title: isNew ? '행사 만들기' : '행사 고치기',
      submitLabel: isNew ? '행사 만들기' : '고친 행사 저장하기',
      doneMessage: isNew ? '행사를 만들었어요' : '행사를 고쳤어요',
      isDirty: isDirty,
      isReady: _name.text.trim().isNotEmpty && startsAt != null && !isEndWrong && !isUntilWrong,
      onSubmit: _send,
      children: [
        ClubNote(isNew ? '부원과 운영진에게만 보이고 알림이 가요. 만든 뒤에 다른 동아리를 초대할 수 있어요.' : '시간이나 장소를 바꾸면 부원에게 알려요.'),
        AppTextField(label: '행사 이름', hint: '겨울 정기 공연', controller: _name, maxLength: 60, onChanged: redraw),
        WhenField(label: '시작하는 때', at: startsAt, onChanged: (at) => setState(() => _startsAt = at)),
        OptionalWhenField(label: '끝나는 때 (없어도 돼요)', at: endsAt, onChanged: (at) => setState(() => _endsAt = at)),
        if (isEndWrong) const ClubFieldError('끝나는 때를 시작하는 때보다 늦게 골라 주세요.'),
        AppTextField(label: '장소 (없어도 돼요)', hint: '학생회관 소극장', controller: _place, maxLength: 100, onChanged: redraw),
        ClubTextArea(label: '설명 (없어도 돼요)', controller: _description, maxLength: 1000, onChanged: redraw),
        AppSwitchRow(
          label: '참석하는지 물어볼게요',
          padding: EdgeInsets.zero,
          value: _answerable,
          onChanged: (answerable) => setState(() => _answerable = answerable),
        ),
        if (_answerable)
          OptionalWhenField(
            label: '언제까지 답을 받을까요? (없으면 시작할 때까지)',
            at: answerUntil,
            onChanged: (at) => setState(() => _answerUntil = at),
          ),
        if (isUntilWrong) const ClubFieldError('답을 받는 마감은 시작하기 전으로 골라 주세요.'),
      ],
    );
  }
}
