import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../classroom_providers.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';
import '../providers/classroom_data_providers.dart';
import 'reservation_parts.dart';
import 'school_connect_view.dart';

final _phonePattern = RegExp(r'^01\d-\d{3,4}-\d{4}$');

/// 01012345678을 010-1234-5678로
String _dashed(String value) => value
    .replaceAll(RegExp(r'\D'), '')
    .replaceFirstMapped(RegExp(r'^(\d{3})(\d{3,4})(\d{4})$'), (m) => '${m[1]}-${m[2]}-${m[3]}');

/// 고른 강의실을 신청한다. 단체, 지도교수, 전화번호는 가장 최근 예약에서 가져와 채운다.
class ApplyView extends ConsumerStatefulWidget {
  const ApplyView({super.key, required this.room, required this.slot, required this.onBack});

  final Classroom room;
  final ClassroomSlot slot;
  final VoidCallback onBack;

  @override
  ConsumerState<ApplyView> createState() => _ApplyViewState();
}

class _ApplyViewState extends ConsumerState<ApplyView> {
  final _purpose = TextEditingController();
  final _organization = TextEditingController();
  final _professor = TextEditingController();
  final _phone = TextEditingController();

  /// null이면 지난 예약을 읽는 중이다.
  bool? _editing;
  bool _read = false;
  bool _busy = false;
  Object? _error;
  String? _invalid;

  @override
  void initState() {
    super.initState();
    _fillFromLast();
  }

  @override
  void dispose() {
    for (final controller in [_purpose, _organization, _professor, _phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _fillFromLast() async {
    // 지난 예약을 못 읽어도 직접 적으면 된다
    final rows = await ref.read(reservationsProvider.future).then((v) => v, onError: (_) => const <Reservation>[]);
    if (!mounted) return;
    final last = rows.fold<Reservation?>(
      null,
      (last, row) => last == null || row.number.compareTo(last.number) > 0 ? row : last,
    );
    if (last != null) {
      _organization.text = last.form.organization;
      _professor.text = last.form.professor;
      _phone.text = last.form.phone;
    }
    setState(
      () => _editing = _organization.text.isEmpty || _professor.text.isEmpty || !_phonePattern.hasMatch(_phone.text),
    );
  }

  bool get _ready => !_busy && _read && _editing != null && _purpose.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_ready) return;
    FocusScope.of(context).unfocus();
    final form = (
      purpose: _purpose.text.trim(),
      organization: _organization.text.trim(),
      professor: _professor.text.trim(),
      phone: _dashed(_phone.text),
    );
    if (form.organization.isEmpty || form.professor.isEmpty) {
      return setState(() => _invalid = '소속 단체와 지도교수를 적어 주세요.');
    }
    if (!_phonePattern.hasMatch(form.phone)) {
      return setState(() => _invalid = '전화번호를 010-0000-0000처럼 적어 주세요.');
    }
    setState(() {
      _busy = true;
      _error = null;
      _invalid = null;
    });
    // 답을 기다리는 사이에 화면을 닫아도 내 예약은 새로 받게 먼저 잡아 둔다
    final container = ProviderScope.containerOf(context);
    try {
      final made = await ref.read(classroomRepositoryProvider).reserve(widget.room, widget.slot, form);
      if (mounted) context.pushReplacement('/classrooms/reservations/${made.number}/done');
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error;
        });
      }
    } finally {
      container.invalidate(reservationsProvider);
    }
  }

  // 다시 보내면 두 번 예약될 수 있어, 서버가 신청 전에 막은 것이 분명할 때만 다시 신청하게 한다
  bool get _canRetry {
    final error = _error;
    final status = error is AppException ? error.statusCode : null;
    return error == null || (status != null && status < 500);
  }

  Widget _action() {
    final error = _error;
    if (!_canRetry) {
      return AppButton(label: '내 예약 확인하기', onPressed: () => context.pushReplacement('/classrooms/reservations'));
    }
    if (error is AppException && error.reason == 'CLASSROOM_TAKEN') {
      return AppButton(label: '다른 강의실 고르기', onPressed: widget.onBack);
    }
    return AppButton(label: _busy ? '신청하고 있어요' : '예약 신청하기', onPressed: _ready ? _submit : null);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (isSchoolDisconnected(error)) return SchoolConnectView(onConnected: () => setState(() => _error = null));
    final textTheme = Theme.of(context).textTheme;
    final slot = widget.slot;
    final message = _invalid ?? (error == null ? null : errorMessageOf(error));
    return AuthLayout(
      footer: [
        if (message != null)
          Semantics(
            liveRegion: true,
            child: Text(keepWords(message), style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand)),
          ),
        _action(),
      ],
      children: [
        Text(keepWords('어떤 일로 써요?'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        Text(
          '${roomLabel(widget.room.building, widget.room.room)} · ${slotLabel(slot)} · ${slot.people}명',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpace.s24),
        AppTextField(
          label: '사용 목적',
          hint: '예: 캡스톤 팀 회의',
          controller: _purpose,
          maxLength: 100,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpace.s20),
        ...switch (_editing) {
          null => const [],
          true => [
            AppTextField(label: '소속 단체', hint: '예: 컴퓨터공학과 학생회', controller: _organization, maxLength: 50),
            const SizedBox(height: AppSpace.s16),
            AppTextField(label: '지도교수', controller: _professor, maxLength: 50),
            const SizedBox(height: AppSpace.s16),
            AppTextField(
              label: '전화번호',
              hint: '010-0000-0000',
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
            ),
          ],
          false => [
            Text(keepWords('지난번에 쓴 내용을 넣었어요'), style: textTheme.titleLarge),
            const SizedBox(height: AppSpace.s4),
            InfoRows([('소속 단체', _organization.text), ('지도교수', _professor.text), ('전화번호', _phone.text)]),
            Align(
              alignment: Alignment.centerLeft,
              child: AppLinkButton(label: '내용 바꾸기', onPressed: () => setState(() => _editing = true)),
            ),
          ],
        },
        const SizedBox(height: AppSpace.s28),
        Text(keepWords('쓰기 전에 알아 두세요'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s8),
        for (final note in const [
          '학교 수업이나 중요한 행사와 겹치면 예약이 취소될 수 있어요.',
          '방학에는 냉난방을 쓰기 어려울 수 있어요.',
          '강의실을 쓰기 전까지 수업과에 들러 사용허가서를 작성해야 해요.',
          '신청한 뒤에는 앱에서 취소할 수 없어요. 취소하려면 수업과에 알려 주세요.',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: Text(keepWords('· $note'), style: textTheme.bodyMedium),
          ),
        CheckboxListTile(
          value: _read,
          onChanged: (value) => setState(() => _read = value ?? false),
          title: Text(keepWords('유의사항을 읽었어요'), style: textTheme.bodyLarge),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}
