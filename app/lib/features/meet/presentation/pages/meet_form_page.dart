import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../classroom/presentation/widgets/slot_picker.dart' show SelectField;
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';
import '../widgets/meet_days.dart';
import '../widgets/meet_gone.dart';

/// 약속 만들기. 팀 채팅방에서 왔으면([roomId]) 초대 화면에서 그 방에 링크를 보낼 수 있게 이어 준다.
class MeetCreatePage extends ConsumerWidget {
  const MeetCreatePage({super.key, required this.roomId});

  final String? roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _MeetForm(
    draftName: 'meet-new',
    title: '약속 만들기',
    initialName: '',
    initial: const MeetTable(dates: [], startTime: '10:00', endTime: '20:00'),
    submitLabel: '만들고 초대하기',
    leaveTitle: '만들지 않고 나갈까요?',
    leaveMessage: '적은 이름과 고른 날짜가 사라져요.',
    onSubmit: (name, table) async {
      final id = await ref.read(meetRepositoryProvider).create(name, table);
      if (!context.mounted) return;
      AppHaptics.success();
      // 초대 화면에서 뒤로 가면 방 안이 나온다
      context.pushReplacement('/meets/$id');
      context.push('/meets/$id/invite${roomId == null ? '' : '?room=${Uri.encodeQueryComponent(roomId!)}'}');
    },
  );
}

/// 약속 고치기. 만든 사람만 연다. 시간을 정한 뒤에는 이름만 고친다.
class MeetEditPage extends ConsumerWidget {
  const MeetEditPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(meetProvider(id));
    final meet = async.isReloading ? null : async.value;
    void close() => context.canPop() ? context.pop() : context.go('/meets/$id');
    if (meet == null || !meet.isCreator) {
      return BackScaffold(
        title: '약속 고치기',
        body: meet != null || isMeetGone(async.error)
            ? MeetGone(onClose: close)
            : async.hasError && !async.isLoading
            ? MessageView.error(async.error!, title: '약속을 불러오지 못했어요', onRetry: () => ref.invalidate(meetProvider(id)))
            : const SkeletonForm(),
      );
    }
    return _MeetForm(
      draftName: 'meet-edit $id',
      title: '약속 고치기',
      initialName: meet.name,
      initial: meet.table,
      submitLabel: '저장하기',
      leaveTitle: '저장하지 않고 나갈까요?',
      leaveMessage: '고친 내용이 사라져요.',
      isNameOnly: meet.confirmed != null,
      onSubmit: (name, table) async {
        await ref.read(meetRepositoryProvider).update(id, name, table);
        if (!context.mounted) return;
        AppHaptics.light();
        showNotice(context, '약속을 고쳤어요');
        close();
      },
    );
  }
}

typedef _Draft = ({String name, List<String> dates, String start, String end});

class _MeetForm extends ConsumerStatefulWidget {
  const _MeetForm({
    required this.draftName,
    required this.title,
    required this.initialName,
    required this.initial,
    required this.submitLabel,
    required this.leaveTitle,
    required this.leaveMessage,
    required this.onSubmit,
    this.isNameOnly = false,
  });

  final String draftName;
  final String title;
  final String initialName;
  final MeetTable initial;
  final String submitLabel;
  final String leaveTitle;
  final String leaveMessage;
  final bool isNameOnly;
  final Future<void> Function(String name, MeetTable table) onSubmit;

  @override
  ConsumerState<_MeetForm> createState() => _MeetFormState();
}

class _MeetFormState extends ConsumerState<_MeetForm> with KeepsDraft<_MeetForm, _Draft> {
  late final _name = TextEditingController(text: widget.initialName);
  late List<String> _dates = widget.initial.dates;
  late String _start = widget.initial.startTime;
  late String _end = widget.initial.endTime;
  bool _busy = false;

  @override
  String get draftName => widget.draftName;

  @override
  _Draft get draft => (name: _name.text, dates: _dates, start: _start, end: _end);

  @override
  set draft(_Draft kept) {
    _name.text = kept.name;
    _dates = kept.dates;
    _start = kept.start;
    _end = kept.end;
  }

  bool get _tableChanged =>
      !listEquals(_dates, widget.initial.dates) || _start != widget.initial.startTime || _end != widget.initial.endTime;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _changeStart(String start) => setState(() {
    _start = start;
    // 끝보다 늦게 고르면 끝을 한 시간 뒤로 민다
    if (minuteOf(_end) <= minuteOf(start)) _end = timeOf(min(minuteOf(start) + 60, dayMinutes));
  });

  void _close() => context.canPop() ? context.pop() : context.go('/meets');

  Future<void> _leave() async {
    final isDirty = _name.text != widget.initialName || _tableChanged;
    if (_busy) return;
    if (isDirty && !await askLeave(context, title: widget.leaveTitle, message: widget.leaveMessage)) return;
    if (mounted) _close();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    await attempt(
      context,
      () => widget.onSubmit(_name.text.trim(), MeetTable(dates: _dates, startTime: _start, endTime: _end)),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _name,
    builder: (context, _) {
      final hasName = _name.text.trim().isNotEmpty;
      final isDirty = _name.text != widget.initialName || _tableChanged;
      return BackScaffold(
        title: widget.title,
        // 적은 것이 없으면 밀어서 뒤로 가는 기본 동작을 그대로 쓴다
        onBack: isDirty || _busy ? _leave : null,
        body: AuthLayout(
          footer: [
            // 무엇이 지워지는지 누르기 전에 늘 보이게 버튼 위에 둔다
            if (widget.initialName.isNotEmpty && _tableChanged)
              Text(keepWords('빠진 날짜와 시간에 고른 칸은 모두 지워져요.'), style: Theme.of(context).textTheme.bodyMedium),
            AppButton(
              label: !hasName
                  ? '약속 이름을 적어 주세요'
                  : _dates.isEmpty
                  ? '날짜를 골라 주세요'
                  : widget.submitLabel,
              onPressed: hasName && _dates.isNotEmpty && !_busy ? _submit : null,
            ),
          ],
          children: [
            AppTextField(
              label: '약속 이름',
              hint: '운영체제 팀플 회의',
              controller: _name,
              maxLength: maxMeetName,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: AppSpace.s28),
            if (widget.isNameOnly)
              Text(
                keepWords('시간을 정한 뒤에는 이름만 고칠 수 있어요. 날짜와 시간은 다시 정하기를 누르면 고칠 수 있어요.'),
                style: Theme.of(context).textTheme.bodyMedium,
              )
            else
              ..._table(context),
          ],
        ),
      );
    },
  );

  List<Widget> _table(BuildContext context) {
    final label = Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold);
    final fields = [
      SelectField(
        label: '시작',
        value: _start,
        items: {for (var minute = 0; minute < dayMinutes; minute += slotMinutes) timeOf(minute): timeOf(minute)},
        onChanged: _changeStart,
      ),
      SelectField(
        label: '끝',
        value: _end,
        items: {
          for (var minute = minuteOf(_start) + slotMinutes; minute <= dayMinutes; minute += slotMinutes)
            timeOf(minute): timeOf(minute),
        },
        onChanged: (end) => setState(() => _end = end),
      ),
    ];
    return [
      Text(keepWords('어떤 날이 좋아요?${_dates.isEmpty ? '' : ' · ${_dates.length}일 골랐어요'}'), style: label),
      const SizedBox(height: AppSpace.s4),
      MeetDays(selected: _dates, kept: widget.initial.dates, onChanged: (dates) => setState(() => _dates = dates)),
      const SizedBox(height: AppSpace.s24),
      Text(keepWords('몇 시부터 몇 시까지 볼까요?'), style: label),
      const SizedBox(height: AppSpace.s8),
      Row(
        spacing: AppSpace.s8,
        children: [for (final field in fields) Expanded(child: field)],
      ),
    ];
  }
}
