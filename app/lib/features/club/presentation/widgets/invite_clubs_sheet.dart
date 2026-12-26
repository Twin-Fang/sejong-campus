import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/search_text.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../providers/club_data_providers.dart';
import 'club_parts.dart';
import 'club_search_field.dart';
import 'club_sheet.dart';

const _max = 6;

/// 행사에 초대할 동아리를 검색해서 고른다. 고른 곳은 검색어가 바뀌어도 위에 남는다. 고른 동아리의 id로 닫힌다.
class InviteClubsSheet extends ConsumerStatefulWidget {
  const InviteClubsSheet({super.key, required this.hidden});

  /// 이미 함께하거나 초대한 동아리.
  final Set<String> hidden;

  @override
  ConsumerState<InviteClubsSheet> createState() => _InviteClubsSheetState();
}

class _InviteClubsSheetState extends ConsumerState<InviteClubsSheet> {
  final _query = TextEditingController();
  Set<String> _picked = const {};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(clubListProvider);
    final matches = searchMatcher(_query.text);
    final open = [...?async.value?.where((it) => !widget.hidden.contains(it.id))];
    final found = open.where((it) => !_picked.contains(it.id) && matches([it.name, it.activity])).toList();
    return ClubSheet(
      title: '어떤 동아리와 함께할까요?',
      actionLabel: _picked.isEmpty ? '초대하기' : '${_picked.length}곳 초대하기',
      onAction: _picked.isEmpty ? null : () => Navigator.pop(context, [..._picked]),
      children: [
        ClubSearchField(hint: '동아리 이름이나 하는 일', controller: _query, onChanged: (_) => setState(() {})),
        for (final club in [...open.where((it) => _picked.contains(it.id)), ...found.take(_max)])
          ClubChoice(
            label: club.name,
            about: club.activity,
            many: true,
            selected: _picked.contains(club.id),
            onTap: () => setState(
              () => _picked = _picked.contains(club.id)
                  ? {..._picked.where((id) => id != club.id)}
                  : {..._picked, club.id},
            ),
          ),
        if (async.hasError && !async.isLoading)
          SectionFailed(
            '동아리를 불러오지 못했어요. ${errorMessageOf(async.error!)}',
            onRetry: () => ref.invalidate(clubListProvider),
          )
        else if (!async.hasValue)
          const SkeletonRow()
        else if (!open.any((it) => matches([it.name, it.activity])))
          const ClubNote('맞는 동아리를 찾지 못했어요. 다른 낱말로 찾아보세요.')
        else if (found.length > _max)
          const ClubNote('이름을 적으면 다른 동아리도 찾을 수 있어요.'),
      ],
    );
  }
}
