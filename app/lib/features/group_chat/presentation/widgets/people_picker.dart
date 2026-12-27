import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../friend/presentation/friend_labels.dart';
import '../../../friend/presentation/widgets/student_row.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/group_chat.dart';

const _checkPath = 'M5 12.500l4.500 4.500L19 7.500';
const _checkSize = 26.0;

// 서버(TeamInviteRequest)의 한도와 같다
const maxInvited = 49;

enum _Source { friends, courses, teams }

/// 팀 채팅방이나 약속에 부를 학생을 친구와 채팅방에서 고른다. [footer]는 화면 아래의 버튼이다.
class PeoplePicker extends ConsumerStatefulWidget {
  const PeoplePicker({
    super.key,
    required this.candidates,
    this.hasTeams = false,
    required this.picked,
    required this.onChanged,
    required this.footer,
  });

  /// 부를 수 있는 학생. 이미 있거나 나갔던 학생은 고를 수 없다.
  final FutureProvider<Candidates> candidates;

  /// 팀 채팅방에서도 고른다.
  final bool hasTeams;
  final List<Candidate> picked;
  final ValueChanged<List<Candidate>> onChanged;
  final List<Widget> footer;

  @override
  ConsumerState<PeoplePicker> createState() => _PeoplePickerState();
}

class _PeoplePickerState extends ConsumerState<PeoplePicker> {
  final _keyword = TextEditingController();
  _Source _source = _Source.friends;

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  bool _isPicked(Candidate one) => widget.picked.any((it) => it.memberId == one.memberId);

  void _toggle(Candidate one) {
    AppHaptics.select();
    widget.onChanged(
      _isPicked(one) ? [...widget.picked.where((it) => it.memberId != one.memberId)] : [...widget.picked, one],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.candidates;
    final async = ref.watch(provider);
    final found = currentOf(async);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: AppLineTabs(
            options: [
              (_Source.friends, '친구'),
              (_Source.courses, '과목 채팅방'),
              if (widget.hasTeams) (_Source.teams, '팀 채팅방'),
            ],
            selected: _source,
            onSelect: (value) => setState(() => _source = value),
          ),
        ),
        Expanded(
          child: found == null
              ? async.hasError && !async.isLoading
                    ? MessageView.error(async.error!, onRetry: () => ref.invalidate(provider))
                    : const SkeletonList(row: SkeletonRow(leading: 48))
              : ListenableBuilder(listenable: _keyword, builder: (_, _) => _list(found)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: widget.footer),
        ),
      ],
    );
  }

  Widget _list(Candidates found) {
    final textTheme = Theme.of(context).textTheme;
    final keyword = _keyword.text.trim();
    final (groups, guide, linkLabel, linkPath) = switch (_source) {
      _Source.friends => ([(name: '', members: found.friends)], '친구를 추가하면 여기에서 부를 수 있어요.', '친구 추가하기', '/friends'),
      _Source.courses => (found.courses, '과목 채팅방에 들어가면 같은 분반 학생을 부를 수 있어요.', '내 과목 보기', '/courses'),
      _Source.teams => (found.teams, '팀 채팅방에 함께 있는 학생을 부를 수 있어요.', '팀 채팅방 만들기', '/chat/new'),
    };
    final shown = [
      for (final group in groups)
        (
          name: group.name,
          members: [
            for (final one in group.members)
              if (one.name.contains(keyword)) one,
          ],
        ),
    ].where((group) => group.members.isNotEmpty);
    final isEmpty = groups.every((group) => group.members.isEmpty);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s16),
      children: [
        if (!isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
            child: AppTextField(
              hint: '이름으로 찾아보세요',
              controller: _keyword,
              textInputAction: TextInputAction.search,
              prefixIcon: const Center(widthFactor: 1, child: LineIcon(searchPath, size: 22)),
            ),
          ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords(isEmpty ? guide : '다른 이름으로 찾아보세요.'), style: textTheme.bodyLarge),
                if (isEmpty)
                  AppLinkButton(
                    label: linkLabel,
                    arrow: true,
                    onPressed: () async {
                      await context.push(linkPath);
                      ref.invalidate(widget.candidates);
                    },
                  ),
              ],
            ),
          ),
        for (final group in shown) ...[
          if (group.name.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s4),
              child: Text(group.name, style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
            ),
          for (final one in group.members) _row(one),
        ],
      ],
    );
  }

  Widget _row(Candidate one) {
    final colors = context.colors;
    final picked = _isPicked(one);
    final state = switch (one.state) {
      CandidateState.invitable => null,
      CandidateState.joined => '함께 있어요',
      CandidateState.left => '링크로 부를 수 있어요',
    };
    final canPick = state == null && (picked || widget.picked.length < maxInvited);
    return MergeSemantics(
      child: Semantics(
        checked: state == null ? picked : null,
        child: StudentRow(
          avatar: one.avatar,
          name: one.name,
          about: one.about,
          onTap: canPick ? () => _toggle(one) : null,
          trailing: [
            if (state != null)
              Text(state, style: Theme.of(context).textTheme.bodyMedium)
            else
              Container(
                width: _checkSize,
                height: _checkSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: picked ? colors.fgBrand : null,
                  border: picked ? null : Border.all(color: colors.fgPlaceholder, width: 2),
                ),
                child: picked ? const LineIcon(_checkPath, size: 16, color: AppColors.onSolid) : null,
              ),
          ],
        ),
      ),
    );
  }
}
