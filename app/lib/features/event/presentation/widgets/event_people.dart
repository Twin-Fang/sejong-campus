import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../friend/presentation/friend_labels.dart' show searchPath;
import '../../../friend/presentation/widgets/student_row.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../event_labels.dart';
import 'checked_person.dart';
import 'event_rows.dart';

const _typing = Duration(milliseconds: 300);
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 신청한 사람을 이름이나 학과로 찾아 현장에서 확인한다.
class EventPeople extends ConsumerStatefulWidget {
  const EventPeople({super.key, required this.eventId, required this.isClosed, required this.onDone});

  final String eventId;

  /// 취소한 행사라 확인할 수 없다.
  final bool isClosed;

  /// 한 사람을 확인했다.
  final VoidCallback onDone;

  @override
  ConsumerState<EventPeople> createState() => _EventPeopleState();
}

class _EventPeopleState extends ConsumerState<EventPeople> {
  final _keyword = TextEditingController();
  Timer? _timer;
  String _query = '';
  EventCheckIn? _done;
  bool _busy = false;

  @override
  void dispose() {
    _timer?.cancel();
    _keyword.dispose();
    super.dispose();
  }

  void _onTyped(String text) {
    _timer?.cancel();
    _timer = Timer(_typing, () => setState(() => _query = text.trim()));
  }

  Future<void> _checkIn(EventPerson person) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${person.name} 님에게 줄까요?',
      message: '${personAbout(person)}. 받은 것으로 확인하면 되돌릴 수 없어요.',
      confirmLabel: '확인하기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    await attempt(context, () async {
      final done = await ref.read(eventRepositoryProvider).checkInByEntry(widget.eventId, person.id);
      if (!mounted) return;
      ref.read(eventPeopleProvider((eventId: widget.eventId, query: _query)).notifier).replace(done.person);
      done.alreadyReceived ? AppHaptics.error() : AppHaptics.success();
      setState(() => _done = done);
      widget.onDone();
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const EventHeading('신청한 사람'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
        child: AppTextField(
          hint: '이름이나 학과로 찾아보세요',
          controller: _keyword,
          maxLength: 50,
          textInputAction: TextInputAction.search,
          prefixIcon: const Center(widthFactor: 1, child: LineIcon(searchPath, size: 22)),
          onChanged: _onTyped,
        ),
      ),
      if (_done case final done?)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
          child: CheckedPerson(done),
        ),
      _rows(),
    ],
  );

  Widget _rows() {
    final provider = eventPeopleProvider((eventId: widget.eventId, query: _query));
    final async = ref.watch(provider), people = currentOf(async);
    if (people == null) {
      return Padding(
        padding: _side,
        child: async.hasError && !async.isLoading
            ? SectionFailed(errorMessageOf(async.error!), onRetry: () => ref.invalidate(provider))
            : const SkeletonRow(lines: [.3, .5]),
      );
    }
    if (people.rows.isEmpty) {
      return EventNote(_query.isEmpty ? '신청하면 여기에 보여요.' : '맞는 사람을 찾지 못했어요. 다른 이름이나 학과로 찾아보세요.');
    }
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final one in people.rows)
          Semantics(
            container: true,
            child: StudentRow(
              avatar: one.avatar,
              name: one.name,
              about: [if (personAbout(one).isNotEmpty) personAbout(one), '${one.number}번째'].join(' · '),
              trailing: [
                if (one.state == EntryState.won && !widget.isClosed)
                  Semantics(
                    container: true,
                    button: true,
                    label: '${one.name} 확인하기',
                    excludeSemantics: true,
                    onTap: _busy ? null : () => _checkIn(one),
                    child: AppButton(
                      label: '확인하기',
                      neutral: true,
                      compact: true,
                      onPressed: _busy ? null : () => _checkIn(one),
                    ),
                  )
                else
                  Text(personStateText(one.state), style: textTheme.bodyMedium),
              ],
            ),
          ),
        if (people.hasMore) LoadMoreButton(label: '더 보기', onLoad: ref.read(provider.notifier).loadMore),
      ],
    );
  }
}
