import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/reservation_parts.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/space.dart';
import '../../space_providers.dart';
import '../providers/space_data_providers.dart';
import '../space_labels.dart';

/// 함께 쓸 사람을 적는 한 줄.
class _Row {
  _Row([Companion? companion])
    : studentId = TextEditingController(text: companion?.studentId),
      name = TextEditingController(text: companion?.name);

  final TextEditingController studentId;
  final TextEditingController name;

  Companion get value => (studentId: studentId.text, name: name.text);
  bool get isBlank => studentId.text.isEmpty && name.text.isEmpty;

  void dispose() {
    studentId.dispose();
    name.dispose();
  }
}

/// 고른 방을 함께 쓸 사람을 적고 신청한다.
class SpaceApplyView extends ConsumerStatefulWidget {
  const SpaceApplyView({super.key, required this.slot, required this.onBack, required this.onReserved});

  final SpaceSlot slot;
  final VoidCallback onBack;
  final void Function(SpaceReservation reservation, List<Companion> companions) onReserved;

  @override
  ConsumerState<SpaceApplyView> createState() => _SpaceApplyViewState();
}

class _SpaceApplyViewState extends ConsumerState<SpaceApplyView> {
  late final _rows = [for (var i = 1; i < _room.minPeople; i++) _Row()];
  Me? _me;
  List<Companion> _known = const [];
  bool _read = false;
  bool _busy = false;
  Object? _error;

  SpaceRoom get _room => widget.slot.room;
  bool get _isFull => _rows.length + 1 >= _room.maxPeople;

  @override
  void initState() {
    super.initState();
    _loadKnown();
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadKnown() async {
    final repository = ref.read(spaceRepositoryProvider);
    // 받는 동안 버려지지 않게 듣는다. 내 정보를 못 읽어도 직접 적으면 된다
    final loading = ref.listenManual(meProvider.future, (_, _) {}).read();
    final me = await loading.then<Me?>((me) => me, onError: (_) => null);
    if (me == null) return;
    final known = await repository.getCompanions(me.id);
    if (!mounted) return;
    setState(() {
      _me = me;
      _known = known;
    });
  }

  void _add([Companion? companion]) => setState(() => _rows.add(_Row(companion)));

  /// 전에 함께 쓴 사람을 빈 줄에 넣고, 빈 줄이 없으면 줄을 더한다.
  void _pick(Companion companion) {
    final blank = _rows.where((row) => row.isBlank).firstOrNull;
    if (blank == null) return _add(companion);
    setState(() {
      blank.studentId.text = companion.studentId;
      blank.name.text = companion.name;
    });
  }

  void _remove(_Row row) {
    setState(() => _rows.remove(row));
    // 지운 줄의 입력 칸이 화면에서 빠진 뒤에 버린다
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  void _forget(Companion companion) {
    setState(() => _known = _known.where((it) => it.studentId != companion.studentId).toList());
    ref.read(spaceRepositoryProvider).saveCompanions(_me!.id, _known);
  }

  Future<void> _submit(List<Companion> people) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    // 답을 기다리는 사이에 화면을 닫아도 내 예약은 새로 받게 먼저 잡아 둔다
    final container = ProviderScope.containerOf(context);
    final repository = ref.read(spaceRepositoryProvider);
    try {
      final made = await repository.reserve(widget.slot, people);
      if (_me case final me?) {
        final ids = {for (final one in people) one.studentId};
        repository.saveCompanions(me.id, [...people, ..._known.where((it) => !ids.contains(it.studentId))]);
      }
      if (mounted) widget.onReserved(made, people);
    } catch (error) {
      if (mounted) {
        if (!isSchoolDisconnected(error)) showErrorNotice(context, errorMessageOf(error));
        setState(() {
          _busy = false;
          _error = error;
        });
      }
    } finally {
      invalidateSpaces(container);
    }
  }

  List<Widget> _footer() {
    final error = _error;
    // 신청이 됐는지 모를 때와 이미 찬 시간에는 같은 신청을 다시 보내지 않게 한다
    if (isUnconfirmed(error)) {
      return [AppButton(label: '내 예약 확인하기', onPressed: () => context.pushReplacement('/classrooms/reservations'))];
    }
    if (error is AppException && error.reason == 'SPACE_TAKEN') {
      return [AppButton(label: '다른 시간 고르기', onPressed: widget.onBack)];
    }
    final (:people, :problem) = checkCompanions(_rows.map((row) => row.value), _room.minPeople);
    final need = problem ?? (_read ? null : '유의사항을 읽고 표시하면 신청할 수 있어요.');
    return [
      if (need != null) Semantics(liveRegion: true, child: MutedText(need, center: true)),
      AppButton(
        label: _busy ? '신청하고 있어요' : '예약 신청하기',
        onPressed: need == null && !_busy ? () => _submit(people) : null,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => LeaveGuard(
    // 신청이 됐는지 모를 때는 다시 적을 것이 없어 묻지 않는다
    isChanged: () => !isUnconfirmed(_error) && _rows.any((row) => !row.isBlank),
    child: isSchoolDisconnected(_error)
        ? SchoolConnectView(onConnected: () => setState(() => _error = null))
        : _form(context),
  );

  Widget _form(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final slot = widget.slot;
    final used = {for (final row in _rows) row.studentId.text};
    final known = _known.where((it) => !used.contains(it.studentId)).toList();
    final canPick = !_isFull || _rows.any((row) => row.isBlank);
    return AuthLayout(
      footer: _footer(),
      children: [
        Text(keepWords('누구와 함께 써요?'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        MutedText('${spaceLabel(slot.kind, _room.name)} · ${spaceTimeLabel(slot)}'),
        const SizedBox(height: AppSpace.s24),
        Text(keepWords('나를 포함해 ${_room.minPeople}명부터 ${_room.maxPeople}명까지 쓸 수 있어요'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s4),
        const MutedText('등록하지 않은 사람은 들어갈 수 없어요. 학번과 이름은 예약할 때 학교에 보내고, 이 기기에만 저장해요.'),
        if (known.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s4,
            children: [
              for (final companion in known)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: AppChip(
                        label: companion.name,
                        selected: false,
                        onTap: canPick ? () => _pick(companion) : null,
                      ),
                    ),
                    _RemoveButton(tooltip: '저장한 ${companion.name} 지우기', onPressed: () => _forget(companion)),
                  ],
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpace.s16),
        MutedText('${_me == null ? '나는' : '${_me!.name}(나) 님은'} 이미 들어 있어요. 함께 쓸 사람만 넣어 주세요.'),
        const SizedBox(height: AppSpace.s16),
        for (final (index, row) in _rows.indexed) ...[
          _CompanionFields(
            key: ObjectKey(row),
            row: row,
            order: index + 1,
            onChanged: () => setState(() {}),
            onRemove: () => _remove(row),
          ),
          const SizedBox(height: AppSpace.s16),
        ],
        if (_isFull)
          MutedText('${_room.maxPeople}명까지 모두 넣었어요.')
        else
          AppButton(label: '한 명 더 넣기', neutral: true, onPressed: _add),
        const SizedBox(height: AppSpace.s28),
        ReadNotes(
          notes: [
            '함께 쓰는 모두가 예약 시작 20분 뒤까지 학술정보원 게이트를 지나야 해요. 그날 한 번이라도 출입했으면 돼요.',
            '지키지 않으면 내역에 예약부도로 남아요.',
            '음식을 가져오거나 먹을 수 없어요.',
            if (slot.kind == SpaceKind.study) '수업이나 강의에는 쓸 수 없어요.',
          ],
          read: _read,
          onChanged: (read) => setState(() => _read = read),
        ),
      ],
    );
  }
}

class _CompanionFields extends StatelessWidget {
  const _CompanionFields({
    super.key,
    required this.row,
    required this.order,
    required this.onChanged,
    required this.onRemove,
  });

  final _Row row;
  final int order;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final studentId = AppTextField(
      label: '학번',
      hint: '8자리',
      controller: row.studentId,
      maxLength: 8,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => onChanged(),
    );
    final name = AppTextField(label: '이름', controller: row.name, maxLength: 30, onChanged: (_) => onChanged());
    final remove = _RemoveButton(
      tooltip: '${row.name.text.isEmpty ? '$order번째 사람' : row.name.text} 빼기',
      onPressed: onRemove,
    );
    // 큰 글자에서는 학번이 잘리지 않게 위아래로 놓는다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '함께 쓸 사람 $order',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (large)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s8,
                children: [studentId, name],
              ),
            )
          else ...[
            Expanded(flex: 5, child: studentId),
            const SizedBox(width: AppSpace.s8),
            Expanded(flex: 4, child: name),
          ],
          remove,
        ],
      ),
    );
  }
}

const _removePath = 'M6 6l12 12M18 6L6 18';

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: LineIcon(_removePath, size: 20, color: context.colors.fgSubtle),
  );
}
