import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// 내가 맡은 일을 다음 운영진에게 넘긴다.
class ClubTransferPage extends ConsumerStatefulWidget {
  const ClubTransferPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubTransferPage> createState() => _ClubTransferPageState();
}

class _ClubTransferPageState extends ConsumerState<ClubTransferPage> with OneRequest {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _transfer(String name) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '$name 운영을 넘길까요?',
      message: '넘기면 나는 운영진에서 빠져요. 부원 명단에도 없으면 동아리 채팅방에서도 나가요. 다시 맡으려면 새 운영진에게 넘겨받아야 해요.',
      confirmLabel: '넘기기',
    );
    if (!confirmed) return;
    final code = _code.text.trim();
    if (!await send(() => ref.read(clubRepositoryProvider).transfer(widget.id, code)) || !mounted) return;
    showNotice(context, '동아리를 넘겼어요');
    refreshPeople(ref, widget.id);
    // 뒤에 쌓인 운영진 화면은 이제 볼 수 없다
    context.go('/clubs/mine');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '다음 운영진에게 넘기기', what: '동아리를', provider: managedClubProvider(widget.id), builder: _content);

  List<Widget> _content(Club club, MyClubs mine) => [
    const ClubNote('받을 사람의 "내 동아리" 화면에 있는 코드를 적으면 내가 맡은 일이 바로 넘어가요.'),
    const SizedBox(height: AppSpace.s12),
    AppTextField(label: '받을 사람의 코드', controller: _code, maxLength: 8, onChanged: (_) => setState(() {})),
    const SizedBox(height: AppSpace.s12),
    AppButton(
      label: '넘기기',
      onPressed: isBusy || _code.text.trim().length != 8 ? null : () => _transfer(club.basics.name),
    ),
  ];
}
