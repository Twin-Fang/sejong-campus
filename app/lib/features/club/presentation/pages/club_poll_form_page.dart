import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club_activity.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_form.dart';
import '../widgets/club_item_view.dart';
import '../widgets/club_parts.dart';

/// 투표 만들기. [pollId]를 주면 고친다.
class ClubPollFormPage extends StatelessWidget {
  const ClubPollFormPage({super.key, required this.id, this.pollId});

  final String id;
  final String? pollId;

  @override
  Widget build(BuildContext context) => ClubItemView(
    clubId: id,
    title: pollId == null ? '투표 만들기' : '투표 고치기',
    what: '투표를',
    provider: pollId == null ? null : clubPollProvider((clubId: id, id: pollId!)),
    builder: (old) => _PollForm(clubId: id, old: old),
  );
}

class _PollForm extends ConsumerStatefulWidget {
  const _PollForm({required this.clubId, required this.old});

  final String clubId;
  final ClubPoll? old;

  @override
  ConsumerState<_PollForm> createState() => _PollFormState();
}

class _PollFormState extends ConsumerState<_PollForm>
    with KeepsDraft<_PollForm, Map<String, Object?>>, ClubDraft<_PollForm> {
  late final _question = TextEditingController(text: widget.old?.question);
  late OptionTexts _options = OptionTexts([...?widget.old?.options.map((it) => it.content)]);
  late bool _multiple = widget.old?.multiple ?? false;
  late bool _anonymous = widget.old?.anonymous ?? false;
  late DateTime? _closesAt = widget.old?.closesAt;

  @override
  String get draftName => 'club-poll ${widget.clubId} ${widget.old?.id}';

  @override
  Map<String, Object?> get draft => {
    'question': _question.text,
    'options': _options.texts,
    'multiple': _multiple,
    'anonymous': _anonymous,
    'closesAt': _closesAt?.toIso8601String(),
  };

  @override
  set draft(Map<String, Object?> kept) {
    _question.text = kept['question']! as String;
    _options.dispose();
    _options = OptionTexts(kept['options']! as List<String>);
    _multiple = kept['multiple']! as bool;
    _anonymous = kept['anonymous']! as bool;
    _closesAt = DateTime.tryParse(kept['closesAt'] as String? ?? '');
  }

  @override
  void dispose() {
    _question.dispose();
    _options.dispose();
    super.dispose();
  }

  Future<String?> _send() async {
    final old = widget.old;
    final id = await ref.read(clubActivityRepositoryProvider).savePoll(widget.clubId, old?.id, (
      question: _question.text.trim(),
      options: _options.texts,
      multiple: _multiple,
      anonymous: _anonymous,
      closesAt: _closesAt,
    ));
    refreshActivity(ref);
    if (old == null) return '/clubs/${widget.clubId}/polls/$id';
    ref.invalidate(clubPollProvider((clubId: widget.clubId, id: id)));
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.old == null;
    // 누가 고른 뒤에는 마감만 바꾼다
    final started = (widget.old?.answered ?? 0) > 0;
    return ClubForm(
      title: isNew ? '투표 만들기' : '투표 고치기',
      submitLabel: isNew ? '투표 시작하기' : '고친 투표 저장하기',
      doneMessage: isNew ? '투표를 시작했어요' : '투표를 고쳤어요',
      isDirty: isDirty,
      isReady: _question.text.trim().isNotEmpty && _options.isReady,
      onSubmit: _send,
      children: [
        ClubNote(started ? '이미 고른 사람이 있어서 마감 시간만 바꿀 수 있어요.' : '부원과 운영진에게만 보이고 알림이 가요.'),
        ClubLocked(
          locked: started,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s20,
            children: [
              AppTextField(label: '질문', hint: '회식은 언제가 좋아요?', controller: _question, maxLength: 100, onChanged: redraw),
              OptionsField(options: _options, onChanged: redraw),
              AppSwitchRow(
                label: '여러 개 고를 수 있어요',
                padding: EdgeInsets.zero,
                value: _multiple,
                onChanged: (multiple) => setState(() => _multiple = multiple),
              ),
              AppSwitchRow(
                label: '익명으로 받을게요',
                description: _anonymous ? '누가 골랐는지는 운영진도 볼 수 없어요.' : null,
                padding: EdgeInsets.zero,
                value: _anonymous,
                onChanged: (anonymous) => setState(() => _anonymous = anonymous),
              ),
            ],
          ),
        ),
        OptionalWhenField(label: '마감하는 때 (없어도 돼요)', at: _closesAt, onChanged: (at) => setState(() => _closesAt = at)),
      ],
    );
  }
}
