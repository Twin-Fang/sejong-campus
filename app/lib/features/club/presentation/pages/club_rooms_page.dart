import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';

const _maxName = 30;

/// 동아리의 채팅방 목록. 부원은 골라 들어가고, 운영진은 만들고 이름을 바꾸고 없앤다.
class ClubRoomsPage extends ConsumerStatefulWidget {
  const ClubRoomsPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubRoomsPage> createState() => _ClubRoomsPageState();
}

class _ClubRoomsPageState extends ConsumerState<ClubRoomsPage> with OneRequest {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// 이 목록과 채팅 탭을 다시 받는다.
  void _refresh() {
    ref.invalidate(clubChatRoomsProvider(widget.id));
    ref.invalidate(chatRoomsProvider(ChatDomain.club));
  }

  // 방에서 나가면 들어가기로 바뀌므로 돌아올 때 다시 받는다
  Future<void> _open(String chatRoomId) async {
    await context.push('/chat/$chatRoomId');
    if (mounted) _refresh();
  }

  Future<void> _enter(ClubChatRoom room) async {
    String? chatRoomId;
    await send(() async => chatRoomId = await ref.read(clubRepositoryProvider).enterChatRoom(widget.id, room.id));
    if (chatRoomId case final id? when mounted) await _open(id);
  }

  Future<void> _create() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final name = _name.text.trim();
    if (!await send(() => ref.read(clubRepositoryProvider).createChatRoom(widget.id, name)) || !mounted) return;
    _name.clear();
    showNotice(context, '채팅방을 만들었어요');
    _refresh();
  }

  Future<void> _rename(ClubChatRoom room) async {
    final renamed = await showAppBottomSheet<bool>(
      context,
      builder: (_) => _RenameSheet(
        name: room.name,
        onRename: (name) => ref.read(clubRepositoryProvider).renameChatRoom(widget.id, room.id, name),
      ),
    );
    if (renamed == null || !mounted) return;
    showNotice(context, '이름을 바꿨어요');
    _refresh();
  }

  Future<void> _delete(ClubChatRoom room) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${room.name} 채팅방을 없앨까요?',
      message: '들어와 있는 사람이 모두 나가고 지난 대화를 다시 볼 수 없어요.',
      confirmLabel: '없애기',
    );
    if (!confirmed) return;
    if (!await send(() => ref.read(clubRepositoryProvider).deleteChatRoom(widget.id, room.id)) || !mounted) return;
    showNotice(context, '채팅방을 없앴어요');
    _refresh();
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '채팅방', provider: clubChatRoomsProvider(widget.id), builder: _content);

  List<Widget> _content(List<ClubChatRoom> rooms, MyClubs mine) {
    final textTheme = Theme.of(context).textTheme;
    final managed = mine.managed.any((it) => it.clubId == widget.id);
    return [
      if (rooms.isEmpty)
        Text(
          keepWords(managed ? '채팅방을 만들면 부원이 들어와 이야기할 수 있어요.' : '운영진이 채팅방을 만들면 여기에 보여요.'),
          style: textTheme.bodyMedium,
        ),
      for (final (index, room) in rooms.indexed) ...[if (index > 0) const Divider(), _room(room, managed: managed)],
      if (managed) ...[
        const SizedBox(height: AppSpace.s28),
        Semantics(header: true, child: Text('새 채팅방 만들기', style: textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s12),
        AppTextField(label: '채팅방 이름', hint: '공연 준비', controller: _name, maxLength: _maxName),
        const SizedBox(height: AppSpace.s12),
        ListenableBuilder(
          listenable: _name,
          builder: (_, _) =>
              AppButton(label: '채팅방 만들기', onPressed: isBusy || _name.text.trim().isEmpty ? null : _create),
        ),
      ],
    ];
  }

  Widget _room(ClubChatRoom room, {required bool managed}) {
    final textTheme = Theme.of(context).textTheme;
    final chatRoomId = room.chatRoomId;
    Widget button(String label, VoidCallback onTap) =>
        AppButton(label: label, neutral: true, compact: true, onPressed: isBusy ? null : onTap);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(keepWords(room.name), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
          Text(
            room.memberCount > 0 ? '${room.memberCount}명이 함께 있어요' : '먼저 들어가 이야기를 시작해 보세요',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.s10),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              chatRoomId == null ? button('들어가기', () => _enter(room)) : button('대화 보기', () => _open(chatRoomId)),
              if (managed) ...[button('이름 바꾸기', () => _rename(room)), button('없애기', () => _delete(room))],
            ],
          ),
        ],
      ),
    );
  }
}

/// 채팅방 이름을 바꾸는 창. 바꾸면 true로 닫히고, 안 되면 까닭을 알리고 그대로 있다.
class _RenameSheet extends StatefulWidget {
  const _RenameSheet({required this.name, required this.onRename});

  final String name;
  final Future<void> Function(String name) onRename;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> with OneRequest {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (await send(() => widget.onRename(_name.text.trim())) && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('채팅방 이름 바꾸기', style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s16),
        AppTextField(label: '채팅방 이름', controller: _name, maxLength: _maxName),
        const SizedBox(height: AppSpace.s16),
        ListenableBuilder(
          listenable: _name,
          builder: (_, _) =>
              AppButton(label: '이름 바꾸기', onPressed: isBusy || _name.text.trim().isEmpty ? null : _submit),
        ),
        const SizedBox(height: AppSpace.s8),
        AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
      ],
    ),
  );
}
