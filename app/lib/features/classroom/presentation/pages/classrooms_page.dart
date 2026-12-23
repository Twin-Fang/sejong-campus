import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';
import '../providers/classroom_data_providers.dart';
import '../widgets/apply_view.dart';
import '../widgets/school_connect_view.dart';
import '../widgets/slot_picker.dart';

// 여섯 곳만 먼저 보이고 나머지는 "더 보기"로 편다
const _first = 6;
const _title = '빈 강의실 예약';

/// 날짜와 시간, 인원으로 빈 강의실을 찾고, 고르면 같은 자리에서 신청한다.
class ClassroomsPage extends ConsumerStatefulWidget {
  const ClassroomsPage({super.key, this.building});

  /// 관심 지도에서 들고 온 건물 이름.
  final String? building;

  @override
  ConsumerState<ClassroomsPage> createState() => _ClassroomsPageState();
}

class _ClassroomsPageState extends ConsumerState<ClassroomsPage> {
  late final _days = bookableDays(seoulNow());
  late ClassroomSlot _slot = (date: _days.first, start: '18:00', end: '20:00', people: 8);
  late String _building = classroomBuildings.contains(widget.building) ? widget.building! : '';
  bool _showAll = false;
  Classroom? _room;

  void _back() {
    setState(() => _room = null);
    // 그사이 예약됐을 수 있어 다시 받는다
    ref.invalidate(freeClassroomsProvider(_slot));
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    if (room != null) {
      return BackScaffold(
        title: _title,
        onBack: _back,
        body: ApplyView(room: room, slot: _slot, onBack: _back),
      );
    }
    final free = ref.watch(freeClassroomsProvider(_slot));
    if (isSchoolDisconnected(free.error) && !free.isLoading) {
      return BackScaffold(
        title: _title,
        body: SchoolConnectView(onConnected: () => ref.invalidate(freeClassroomsProvider(_slot))),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    final buildings = {...?free.value?.map((r) => r.building), if (_building.isNotEmpty) _building}.toList()..sort();
    return BackScaffold(
      title: _title,
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
            child: Text(keepWords('언제 쓸 강의실을 찾아요?'), style: textTheme.headlineMedium),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
              child: AppLinkButton(label: '내 예약 보기', onPressed: () => context.push('/classrooms/reservations')),
            ),
          ),
          SlotPicker(
            days: _days,
            slot: _slot,
            onChanged: (slot) => setState(() {
              _slot = slot;
              _showAll = false;
            }),
          ),
          const SizedBox(height: AppSpace.s24),
          const SectionGap(),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s20,
              children: [
                SelectField(
                  label: '건물',
                  value: _building,
                  items: {'': '모든 건물', for (final name in buildings) name: name},
                  onChanged: (name) => setState(() {
                    _building = name;
                    _showAll = false;
                  }),
                ),
                Loadable(value: free, onRetry: () => ref.invalidate(freeClassroomsProvider(_slot)), builder: _rooms),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rooms(List<Classroom> found) {
    final textTheme = Theme.of(context).textTheme;
    final rows = found.where((r) => _building.isEmpty || r.building == _building).toList();
    if (rows.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          Text(keepWords('날짜나 시간, 인원을 바꿔 보세요'), style: textTheme.titleLarge),
          Text(keepWords('이 조건에 빌릴 수 있는 강의실이 없어요.'), style: textTheme.bodyMedium),
        ],
      );
    }
    final hidden = _showAll ? 0 : rows.length - _first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${rows.length}곳이 비어 있어요', style: textTheme.titleLarge),
        for (final room in _showAll ? rows : rows.take(_first)) ...[
          _RoomRow(room: room, onTap: () => setState(() => _room = room)),
          const Divider(),
        ],
        if (hidden > 0) ...[
          const SizedBox(height: AppSpace.s16),
          AppButton(label: '$hidden곳 더 보기', neutral: true, onPressed: () => setState(() => _showAll = true)),
        ],
      ],
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.room, required this.onTap});

  final Classroom room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final remark = room.remark;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s2,
            children: [
              Text(roomLabel(room.building, room.room), style: textTheme.titleLarge),
              Text(
                '${room.capacity}명까지 · ${room.autoConfirmed ? '신청하면 바로 확정돼요' : '학교가 확인한 뒤 확정돼요'}',
                style: textTheme.bodyMedium,
              ),
              if (remark != null) Text(keepWords(remark), style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
