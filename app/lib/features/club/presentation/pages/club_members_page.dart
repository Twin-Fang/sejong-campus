import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';

/// 부원 명단. 운영진은 학번으로 부원을 넣고 뺀다.
class ClubMembersPage extends ConsumerStatefulWidget {
  const ClubMembersPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubMembersPage> createState() => _ClubMembersPageState();
}

class _ClubMembersPageState extends ConsumerState<ClubMembersPage> with OneRequest {
  final _studentIds = TextEditingController();
  ClubMembersAdded? _result;

  @override
  void dispose() {
    _studentIds.dispose();
    super.dispose();
  }

  /// 명단과 내가 속한 동아리를 다시 받는다. 운영진이 자기 학번을 넣거나 뺄 수도 있다.
  void _refresh() {
    ref.invalidate(clubMembersProvider(widget.id));
    ref.invalidate(myClubsProvider);
  }

  Future<void> _add(List<String> studentIds) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final added = await send(() async {
      _result = await ref.read(clubRepositoryProvider).addMembers(widget.id, studentIds);
    });
    if (!added) return;
    _studentIds.clear();
    _refresh();
  }

  Future<void> _remove(ClubPerson person) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${person.name} 님을 부원에서 뺄까요?',
      message: '이 동아리의 채팅방에서도 모두 나가요. 운영진이 다시 넣을 수 있어요.',
      confirmLabel: '빼기',
    );
    if (!confirmed) return;
    if (!await send(() => ref.read(clubRepositoryProvider).removeMember(widget.id, person.id)) || !mounted) return;
    showNotice(context, '부원에서 뺐어요');
    _refresh();
  }

  Future<void> _leave({required bool managed}) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '동아리에서 빠질까요?',
      message: managed ? '부원 명단에서만 빠지고 운영진은 그대로예요.' : '이 동아리의 채팅방에서도 모두 나가요. 운영진이 다시 넣을 수 있어요.',
      confirmLabel: '빠지기',
    );
    if (!confirmed) return;
    if (!await send(() => ref.read(clubRepositoryProvider).leave(widget.id)) || !mounted) return;
    showNotice(context, '부원에서 빠졌어요');
    ref.invalidate(myClubsProvider);
    ref.invalidate(chatRoomsProvider(ChatDomain.club));
    context.canPop() ? context.pop() : context.go('/clubs/${widget.id}');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '부원', provider: clubMembersProvider(widget.id), builder: _content);

  List<Widget> _content(ClubMembers people, MyClubs mine) {
    final textTheme = Theme.of(context).textTheme;
    final managed = mine.managed.any((it) => it.clubId == widget.id);
    Widget heading(String text) => Semantics(header: true, child: Text(text, style: textTheme.titleLarge));
    return [
      if (managed) ...[
        heading('부원 넣기'),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords('여러 명이면 학번을 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 보세요.'), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s12),
        AppTextField(
          label: '학번',
          controller: _studentIds,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: AppSpace.s12),
        ListenableBuilder(
          listenable: _studentIds,
          builder: (_, _) {
            final studentIds = studentIdsOf(_studentIds.text);
            return AppButton(
              label: studentIds.length > 1 ? '${studentIds.length}명 부원으로 넣기' : '부원으로 넣기',
              onPressed: isBusy || studentIds.isEmpty ? null : () => _add(studentIds),
            );
          },
        ),
        if (_result case final result?)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Text(addedLines(result).join('\n'), style: textTheme.bodyMedium),
            ),
          ),
        const SizedBox(height: AppSpace.s28),
      ],
      heading('운영진 ${people.managers.length}'),
      for (final person in people.managers) _PersonRow(person),
      const SizedBox(height: AppSpace.s28),
      heading('부원 ${people.members.length}'),
      if (people.members.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Text('부원을 넣으면 여기에 보여요.', style: textTheme.bodyMedium),
        ),
      for (final person in people.members)
        _PersonRow(person, onRemove: managed && !isBusy ? () => _remove(person) : null),
      if (mine.joined.any((it) => it.clubId == widget.id)) ...[
        const SizedBox(height: AppSpace.s12),
        AppButton(
          label: '동아리에서 빠지기',
          neutral: true,
          onPressed: isBusy ? null : () => _leave(managed: managed),
        ),
      ],
    ];
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow(this.person, {this.onRemove});

  final ClubPerson person;

  /// 있으면 부원에서 뺄 수 있다.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final about = [?person.role, ?person.studentId, if (person.mine) '나'].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          AvatarImage(person.avatar, size: 40),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(keepWords(person.name), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.semibold)),
                  if (about.isNotEmpty) Text(about, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          if (onRemove != null)
            Semantics(
              button: true,
              label: '${person.name} 님을 부원에서 빼기',
              onTap: onRemove,
              excludeSemantics: true,
              child: AppButton(label: '빼기', neutral: true, compact: true, onPressed: onRemove),
            ),
        ],
      ),
    );
  }
}
