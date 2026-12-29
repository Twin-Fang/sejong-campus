import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';
import '../widgets/meet_all_tab.dart';
import '../widgets/meet_done.dart';
import '../widgets/meet_gone.dart';
import '../widgets/meet_grid.dart';
import '../widgets/meet_menu.dart';
import '../widgets/meet_mine_tab.dart';

const _sharePath = 'M12 4v11M8 8l4-4 4 4M5 13v6h14v-6';

// 웹(useMeet)과 같은 간격이다
const _refreshInterval = Duration(seconds: 10);

/// 약속 방. 알림을 누르면 여는 화면이다. 다른 사람의 시간은 짧은 간격으로, 그리고 화면으로 돌아올 때 다시 받는다.
class MeetRoomPage extends ConsumerStatefulWidget {
  const MeetRoomPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<MeetRoomPage> createState() => _MeetRoomPageState();
}

class _MeetRoomPageState extends ConsumerState<MeetRoomPage> with KeepsDraft<MeetRoomPage, ({Set<String>? slots})> {
  late final _repository = ref.read(meetRepositoryProvider);
  late final Timer _timer;
  Meet? _meet;
  Object? _error;

  /// 칠했지만 저장하지 않은 내 시간. 다시 받아도 되돌아가지 않게 따로 둔다.
  Set<String>? _slots;

  /// 끌기 시작할 때의 내 시간. 끄는 중이 아니면 null이다.
  Set<String>? _before;
  bool _saving = false;

  /// 이미 고른 내 시간을 고치고 있다. 아직 고르지 않았으면 이 값과 상관없이 칠하는 것부터 보인다.
  bool _edits = false;

  /// 칠하거나 저장하는 사이에 떠난 요청의 답은 옛것이라 버린다.
  int _latest = 0;

  @override
  String get draftName => 'meet ${widget.id}';

  @override
  ({Set<String>? slots}) get draft => (slots: _slots);

  @override
  set draft(({Set<String>? slots}) kept) {
    _slots = kept.slots;
    if (kept.slots != null) _edits = true;
  }

  Set<String> get _saved => _meet?.me?.slots ?? const {};
  Set<String> get _mine => _slots ?? _saved;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(_refreshInterval, (_) {
      final isShown =
          TickerMode.valuesOf(context).enabled && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (isShown && !_saving && _before == null) _refresh();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final mine = ++_latest;
    Meet? found;
    Object? error;
    try {
      found = await _repository.getMeet(widget.id);
    } catch (caught) {
      error = caught;
    }
    if (!mounted || mine != _latest) return;
    setState(() {
      _error = error;
      if (found == null) return;
      _meet = found;
      // 표에서 빠진 칸은 버린다. 시간을 정했으면 더 고칠 수 없다
      final kept = found.confirmed == null ? _slots?.intersection({...found.table.slots}) : null;
      _slots = kept == null || setEquals(kept, _saved) ? null : kept;
    });
  }

  void _change(Set<String> slots) => _slots = setEquals(slots, _saved) ? null : slots;

  /// from에서 to까지의 네모를 모두 칠하거나 지운다. 처음 칸이 칠해져 있었으면 지운다.
  void _draw(MeetCell from, MeetCell to) {
    final MeetTable(:dates, :rows) = _meet!.table;
    _latest++;
    final before = _before ??= _mine;
    final inside = {
      for (var day = min(from.day, to.day); day <= max(from.day, to.day); day++)
        for (var row = min(from.row, to.row); row <= max(from.row, to.row); row++) slotOf(dates[day], rows[row]),
    };
    final erases = before.contains(slotOf(dates[from.day], rows[from.row]));
    setState(() => _change(erases ? before.difference(inside) : before.union(inside)));
  }

  void _endDraw() => setState(() => _before = null);

  Future<void> _save(Set<String> slots) async {
    _latest++;
    setState(() => _saving = true);
    try {
      await _repository.saveSlots(widget.id, [...slots]..sort());
      if (!mounted) return;
      AppHaptics.light();
      showNotice(context, '내 시간을 저장했어요');
      // 새로 받은 뒤에 넘겨야 옛 시간이 잠깐 보이지 않는다
      await _refresh();
      if (!mounted) return;
      setState(() {
        // 저장하는 사이에 더 칠했으면 그대로 둔다
        if (_slots != null && setEquals(_slots, slots)) _slots = null;
        if (_slots == null) _edits = false;
      });
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      if (isMeetStale(error)) {
        await _refresh();
        if (mounted) showErrorNotice(context, '약속이 바뀌어서 새로 불러왔어요. 내 시간을 다시 확인해 주세요.');
      } else if (isMeetGone(error)) {
        setState(() => _error = error);
      } else {
        showErrorNotice(context, '내 시간을 저장하지 못했어요. ${errorMessageOf(error)}');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool get _isPainting => _meet?.confirmed == null && (_edits || !(_meet?.me?.responded ?? false));

  /// 칠하던 것을 버리고 모두의 시간으로 돌아간다.
  Future<void> _stopEditing() async {
    if (_slots != null && !await askLeave(context, title: '저장하지 않고 나갈까요?', message: '칠한 시간이 사라져요.')) return;
    if (!mounted) return;
    setState(() {
      _slots = _before = null;
      _edits = false;
    });
  }

  void _close() => context.canPop() ? context.pop() : context.go('/meets');

  Future<void> _leave() async {
    if (await askLeave(context, title: '저장하지 않고 나갈까요?', message: '칠한 시간이 사라져요.') && mounted) _close();
  }

  @override
  Widget build(BuildContext context) {
    final meet = isMeetGone(_error) ? null : _meet;
    return RefetchOnReturn(
      path: '/meets/${widget.id}',
      onReturn: () {
        if (!_saving && _before == null) _refresh();
      },
      child: BackScaffold(
        title: meet?.name ?? '약속',
        onBack: meet != null && _isPainting && (meet.me?.responded ?? false)
            ? _stopEditing
            : meet != null && _slots != null
            ? _leave
            : context.canPop()
            ? null
            : _close,
        actions: [
          if (meet != null && meet.confirmed == null && !_isPainting)
            TextButton(
              onPressed: () => setState(() => _edits = true),
              style: TextButton.styleFrom(foregroundColor: context.colors.fgNeutral),
              child: const Text('내 시간 고치기'),
            ),
          if (meet != null) ...[
            IconButton(
              tooltip: '초대하기',
              onPressed: () => context.push('/meets/${meet.id}/invite'),
              icon: const LineIcon(_sharePath),
            ),
            MeetMenu(meet: meet),
          ],
        ],
        body: meet == null ? _pending() : _body(meet),
      ),
    );
  }

  Widget _pending() => switch (_error) {
    null => const SkeletonPage(
      children: [Skeleton(height: 44), SizedBox(height: 20), Skeleton(height: 480, radius: 16)],
    ),
    final error when isMeetGone(error) => MeetGone(onClose: _close),
    final error => MessageView.error(
      error,
      title: '약속을 불러오지 못했어요',
      onRetry: () {
        setState(() => _error = null);
        _refresh();
      },
    ),
  };

  Widget _body(Meet meet) {
    if (meet.confirmed case final time?) return MeetDone(meet: meet, time: time, onRefresh: _refresh);
    if (!_isPainting) return MeetAllTab(meet: meet, onRefresh: _refresh);
    return MeetMineTab(
      meet: meet,
      slots: _mine,
      isDirty: _slots != null,
      isSaving: _saving,
      onDraw: _draw,
      onDrawEnd: _endDraw,
      onFill: (slots) {
        AppHaptics.select();
        setState(() => _change(slots));
      },
      onSave: _save,
    );
  }
}
