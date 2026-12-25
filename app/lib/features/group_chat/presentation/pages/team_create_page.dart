import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../domain/entities/group_chat.dart';
import '../../group_chat_providers.dart';
import '../widgets/people_picker.dart';

// 서버(TeamChatRequest)의 한도와 같다
const _maxName = 30;
const _faceSize = 56.0;

/// 팀 채팅방 만들기. 부를 학생을 고르고 이름을 정한다.
class TeamCreatePage extends StatelessWidget {
  const TeamCreatePage({super.key});

  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '채팅을 불러오지 못했어요',
    frame: (body) => BackScaffold(title: '팀 채팅방 만들기', body: body),
    builder: (_) => const _Form(),
  );
}

typedef _Draft = ({List<Candidate> picked, String name, bool isNaming});

class _Form extends ConsumerStatefulWidget {
  const _Form();

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  final _name = TextEditingController();
  List<Candidate> _picked = const [];
  bool _isNaming = false;
  bool _busy = false;

  @override
  String get draftName => 'team-chat';

  @override
  _Draft get draft => (picked: _picked, name: _name.text, isNaming: _isNaming);

  @override
  set draft(_Draft kept) {
    _picked = kept.picked;
    _name.text = kept.name;
    _isNaming = kept.isNaming;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    String? roomId;
    await attempt(
      context,
      () async => roomId = await ref.read(groupChatRepositoryProvider).createTeam(_name.text.trim(), [
        for (final one in _picked) one.memberId,
      ]),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (roomId == null) return;
    context.pushReplacement('/chat/$roomId');
    // 아무도 고르지 않았으면 링크로 부르는 화면까지 연다
    if (_picked.isEmpty) context.push('/chat/$roomId/invite');
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '팀 채팅방 만들기',
    onBack: _isNaming ? () => setState(() => _isNaming = false) : null,
    body: _isNaming ? _naming() : _picking(),
  );

  Widget _picking() => PeoplePicker(
    candidates: candidatesProvider(null),
    picked: _picked,
    onChanged: (picked) => setState(() => _picked = picked),
    footer: [
      AppButton(
        label: _picked.isEmpty ? '함께할 사람을 골라 주세요' : '${_picked.length}명 골랐어요 · 다음',
        onPressed: _picked.isEmpty ? null : () => setState(() => _isNaming = true),
      ),
      if (_picked.isEmpty) AppLinkButton(label: '링크로 부를게요', onPressed: () => setState(() => _isNaming = true)),
    ],
  );

  Widget _naming() {
    final textTheme = Theme.of(context).textTheme;
    final me = ref.watch(meProvider).value;
    return AuthLayout(
      footer: [
        ListenableBuilder(
          listenable: _name,
          builder: (_, _) => AppButton(
            label: _busy ? '만들고 있어요' : '채팅방 만들기',
            onPressed: _busy || _name.text.trim().isEmpty ? null : _create,
          ),
        ),
      ],
      children: [
        Text(keepWords('방 이름을\n정해 주세요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s20),
        AppTextField(
          hint: '예: 캡스톤 3조',
          controller: _name,
          maxLength: _maxName,
          autofocus: true,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords('방에 있는 사람에게 모두 이 이름으로 보여요.'), style: textTheme.bodyMedium),
        if (_picked.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s28),
          Wrap(
            spacing: AppSpace.s16,
            runSpacing: AppSpace.s16,
            children: [
              for (final (avatar, name) in [
                (me?.avatar ?? Avatar.gate, '나'),
                for (final one in _picked) (one.avatar, one.name),
              ])
                Column(
                  spacing: AppSpace.s4,
                  children: [
                    AvatarImage(avatar, size: _faceSize),
                    Text(name, style: textTheme.labelSmall),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}
