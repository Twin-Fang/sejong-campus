import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';
import '../widgets/end_field.dart';

const _titleLength = 40;
const _bodyLength = 300;

String _stateOf(AdminPopup popup) => popup.isShown
    ? '보이고 있어요'
    : popup.enabled && popup.startsAt.isAfter(DateTime.now())
    ? '${longTime(seoulTime(popup.startsAt))}부터 보여요'
    : popup.enabled
    ? '끝났어요'
    : '내렸어요';

/// 앱을 켤 때 뜨는 팝업 공지의 목록.
class AdminPopupsPage extends ConsumerWidget {
  const AdminPopupsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminLoader(
    title: '팝업 공지',
    value: ref.watch(adminPopupsProvider),
    onRetry: () => ref.invalidate(adminPopupsProvider),
    builder: (popups) => AdminScaffold(
      title: '팝업 공지',
      onRefresh: () => ref.refresh(adminPopupsProvider.future).then((_) {}, onError: (_) {}),
      footer: [AppButton(label: '팝업 공지 쓰기', onPressed: () => context.push('/admin/popups/new'))],
      children: [
        if (popups.isEmpty) const AdminNote('급히 알릴 일이 생기면 팝업 공지를 써 보세요.'),
        for (final popup in popups) ...[
          AdminItem(
            title: popup.title,
            about: '${longTime(seoulTime(popup.endsAt))}까지',
            tail: _stateOf(popup),
            onTap: () => context.push('/admin/popups/${popup.id}'),
          ),
          const Divider(),
        ],
      ],
    ),
  );
}

/// 팝업 공지 하나를 보고 내린다.
class AdminPopupPage extends ConsumerStatefulWidget {
  const AdminPopupPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AdminPopupPage> createState() => _AdminPopupPageState();
}

class _AdminPopupPageState extends ConsumerState<AdminPopupPage> with AdminAction {
  Future<void> _takeDown(AdminPopup popup) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '팝업 공지를 내릴까요?',
      message: '이제 학생에게 뜨지 않아요. 다시 알리려면 새로 써 주세요.',
      confirmLabel: '내리기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final done = await run(() => ref.read(adminRepositoryProvider).takeDownPopup(popup));
    refreshAdminPopups(container);
    if (done && mounted) showNotice(context, '팝업 공지를 내렸어요');
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: '팝업 공지',
    value: ref.watch(adminPopupsProvider),
    onRetry: () => ref.invalidate(adminPopupsProvider),
    builder: (popups) {
      final popup = popups.where((popup) => popup.id == widget.id).firstOrNull;
      if (popup == null) return const AdminScaffold(title: '팝업 공지', children: [AdminNote('팝업 공지를 찾지 못했어요.')]);
      final canTakeDown = popup.enabled && popup.endsAt.isAfter(DateTime.now());
      return AdminScaffold(
        title: '팝업 공지',
        footer: [if (canTakeDown) AppButton(label: '팝업 공지 내리기', onPressed: isBusy ? null : () => _takeDown(popup))],
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: StateLabel(_stateOf(popup), active: popup.isShown),
          ),
          AdminQuote(popup.title, isStrong: true),
          AdminQuote(popup.body),
          AdminFacts([
            (label: '올린 때', value: longTime(seoulTime(popup.startsAt)), note: ''),
            (label: '끝나는 때', value: longTime(seoulTime(popup.endsAt)), note: ''),
            if (popup.url.isNotEmpty) (label: '링크', value: popup.url, note: ''),
          ]),
        ],
      );
    },
  );
}

/// 팝업 공지를 쓴다. 먼저 글을 적고, 그다음 언제까지 보일지 정한다. 적은 글은 두 화면에 이어진다.
class AdminPopupFormPage extends ConsumerStatefulWidget {
  const AdminPopupFormPage({super.key});

  @override
  ConsumerState<AdminPopupFormPage> createState() => _AdminPopupFormPageState();
}

class _AdminPopupFormPageState extends ConsumerState<AdminPopupFormPage> with AdminAction {
  final _title = TextEditingController(), _body = TextEditingController();
  bool _isChoosingEnd = false;
  EndChoice _choice = EndChoice.threeHours;
  DateTime? _picked;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '올리지 않고 나갈까요?',
      message: '적은 내용이 사라져요.',
      confirmLabel: '나가기',
    );
    if (confirmed && mounted) context.pop();
  }

  Future<void> _publish(DateTime end) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '팝업 공지를 올릴까요?',
      message: '앱을 켜는 모든 학생에게 바로 떠요. ${longTime(end)}까지 보여요.',
      confirmLabel: '올리기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    // 서울 시각으로 고른 값을 서버가 받는 시각으로 바꾼다
    final endsAt = DateTime.utc(end.year, end.month, end.day, end.hour, end.minute).subtract(const Duration(hours: 9));
    final done = await run(
      () => ref
          .read(adminRepositoryProvider)
          .createPopup(title: _title.text.trim(), body: _body.text.trim(), endsAt: endsAt),
    );
    refreshAdminPopups(container);
    if (!done || !mounted) return;
    showNotice(context, '팝업 공지를 올렸어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isChoosingEnd) return _endStep();
    final isEmpty = _title.text.trim().isEmpty, isBlank = _body.text.trim().isEmpty;
    return AdminScaffold(
      title: '팝업 공지 쓰기',
      onBack: isEmpty && isBlank ? null : _leave,
      footer: [
        AppButton(
          label: '끝나는 때 정하기',
          onPressed: isEmpty || isBlank ? null : () => setState(() => _isChoosingEnd = true),
        ),
      ],
      children: [
        const AdminNote('앱을 켜면 창으로 떠요. 푸시는 보내지 않아요.'),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s20,
            children: [
              AppTextField(
                label: '제목',
                hint: '예: 로그인이 늦어지고 있어요',
                controller: _title,
                maxLength: _titleLength,
                onChanged: (_) => setState(() {}),
              ),
              AppTextField(
                label: '내용',
                hint: '무슨 일이 있고, 지금 무엇을 할 수 있는지 적어 주세요',
                controller: _body,
                maxLength: _bodyLength,
                minLines: 5,
                maxLines: 10,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _endStep() {
    final textTheme = Theme.of(context).textTheme;
    final end = _choice.endFrom(seoulNow(), _picked), isReady = end != null && end.isAfter(seoulNow());
    return AdminScaffold(
      title: '언제까지 보일까요?',
      onBack: () => setState(() => _isChoosingEnd = false),
      footer: [
        if (end != null && !isReady) const EffectNote('지금보다 뒤의 시각을 골라 주세요.'),
        AppButton(label: '팝업 공지 올리기', onPressed: isBusy || !isReady ? null : () => _publish(end)),
      ],
      children: [
        EndField(
          options: const [EndChoice.hour, EndChoice.threeHours, EndChoice.tonight, EndChoice.pick],
          choice: _choice,
          picked: _picked,
          onChoose: (choice) => setState(() => _choice = choice),
          onPick: (picked) => setState(() => _picked = picked),
        ),
        const SectionGap(),
        const AdminHeading('학생에게 이렇게 보여요'),
        Container(
          margin: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
          padding: const EdgeInsets.all(AppSpace.s24),
          decoration: BoxDecoration(
            border: Border.all(color: context.colors.strokeWeak),
            borderRadius: BorderRadius.circular(AppRadius.r6),
          ),
          child: Column(
            spacing: AppSpace.s8,
            children: [
              Text(keepWords(_title.text.trim()), textAlign: TextAlign.center, style: textTheme.titleLarge),
              Text(keepWords(_body.text.trim()), textAlign: TextAlign.center, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
