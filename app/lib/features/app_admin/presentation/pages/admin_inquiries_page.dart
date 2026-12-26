import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_files.dart';
import '../widgets/admin_paged.dart';
import '../widgets/admin_parts.dart';

const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';
const _maxAnswer = 2000;

/// 문의와 오류 제보의 목록.
class AdminInquiriesPage extends ConsumerStatefulWidget {
  const AdminInquiriesPage({super.key});

  @override
  ConsumerState<AdminInquiriesPage> createState() => _AdminInquiriesPageState();
}

class _AdminInquiriesPageState extends ConsumerState<AdminInquiriesPage> {
  InquiryState _state = InquiryState.open;
  int _pages = 1;

  @override
  Widget build(BuildContext context) {
    final keys = [for (var page = 0; page < _pages; page++) (state: _state, page: page)];
    return AdminScaffold(
      title: '문의',
      onRefresh: () async {
        ref.invalidate(adminInquiriesProvider);
        await ref.read(adminInquiriesProvider(keys.first).future).then((_) {}, onError: (_) {});
      },
      children: [
        AppLineTabs(
          options: [for (final state in InquiryState.values) (state, state.label)],
          selected: _state,
          onSelect: (state) => setState(() {
            _state = state;
            _pages = 1;
          }),
        ),
        ...pagedRows(
          pages: [for (final key in keys) ref.watch(adminInquiriesProvider(key))],
          empty: _state.empty,
          row: (inquiry) => AdminItem(
            title: inquiry.content,
            about: inquiry.typeLabel,
            tail: pastText(inquiry.createdAt),
            onTap: () => context.push('/admin/inquiries/${inquiry.id}'),
          ),
          onMore: () => setState(() => _pages++),
          onRetry: () => ref.invalidate(adminInquiriesProvider(keys.last)),
        ),
      ],
    );
  }
}

/// 문의 하나를 읽고 답한다. 오류 제보 푸시를 누르면 이 화면이 열린다.
class AdminInquiryPage extends ConsumerStatefulWidget {
  const AdminInquiryPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AdminInquiryPage> createState() => _AdminInquiryPageState();
}

class _AdminInquiryPageState extends ConsumerState<AdminInquiryPage> with AdminAction {
  final _answer = TextEditingController();

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  // 그사이 다른 사람이 바꿨으면 새로 받아 보인다. 적던 답변은 그대로 둔다
  void _onError(AppException error) => ref.invalidate(adminInquiryProvider(widget.id));

  Future<void> _send(AdminInquiry inquiry) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '답변을 보낼까요?',
      message: '학생의 알림함과 앱 푸시로 알려요. 보낸 뒤에는 고칠 수 없어요.',
      confirmLabel: '답변 보내기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final done = await run(
      () => ref.read(adminRepositoryProvider).answerInquiry(inquiry, _answer.text.trim()),
      onError: _onError,
    );
    if (!done) return;
    refreshAdminWork(container);
    if (!mounted) return;
    _answer.clear();
    showNotice(context, '답변을 보냈어요');
  }

  Future<void> _more(AdminInquiry inquiry) async {
    final state = await showChoiceSheet<InquiryState>(
      context,
      title: '문의 처리',
      choices: [
        if (inquiry.state == InquiryState.open)
          (value: InquiryState.inProgress, label: '처리 중으로 바꾸기', detail: '답변을 준비하고 있다고 표시해요'),
        (value: InquiryState.done, label: '답변 없이 처리하기', detail: '학생에게 알리지 않고 처리함으로 옮겨요'),
      ],
    );
    if (state == null || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final done = await run(() => ref.read(adminRepositoryProvider).changeInquiry(inquiry, state), onError: _onError);
    if (!done) return;
    refreshAdminWork(container);
    if (mounted) showNotice(context, state == InquiryState.done ? '처리함으로 바꿨어요' : '처리 중으로 바꿨어요');
  }

  Future<void> _leave() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '답변을 보내지 않고 나갈까요?',
      message: '적은 내용이 사라져요.',
      confirmLabel: '나가기',
    );
    if (confirmed && mounted) context.canPop() ? context.pop() : context.go('/me');
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: '문의',
    value: ref.watch(adminInquiryProvider(widget.id)),
    onRetry: () => ref.invalidate(adminInquiryProvider(widget.id)),
    skeleton: const SkeletonDetail(facts: 2),
    builder: _page,
  );

  Widget _page(AdminInquiry inquiry) {
    final isDone = inquiry.state == InquiryState.done, isEmpty = _answer.text.trim().isEmpty;
    final by = inquiry.handledBy, at = inquiry.handledAt;
    return AdminScaffold(
      title: inquiry.typeLabel,
      onBack: isEmpty ? null : _leave,
      actions: [
        if (!isDone)
          IconButton(
            tooltip: '문의 처리',
            onPressed: isBusy ? null : () => _more(inquiry),
            icon: const LineIcon(_morePath, size: 20),
          ),
      ],
      footer: [
        if (!isDone)
          AppButton(label: isBusy ? '보내고 있어요' : '답변 보내기', onPressed: isBusy || isEmpty ? null : () => _send(inquiry)),
      ],
      children: [
        AdminNote('${pastText(inquiry.createdAt)}${inquiry.state == InquiryState.inProgress ? ' · 처리 중' : ''}'),
        AdminQuote(inquiry.content, isStrong: true),
        AdminFiles(inquiry.images),
        AdminFacts([
          personFact('보낸 학생', inquiry.sender),
          if (inquiry.environment.isNotEmpty || inquiry.screen != null)
            (
              label: '함께 보낸 정보',
              value: inquiry.environment.isEmpty ? '없어요' : inquiry.environment,
              note: inquiry.screen == null ? '' : '보던 화면: ${inquiry.screen}',
            ),
        ]),
        const SizedBox(height: AppSpace.s8),
        const SectionGap(),
        if (isDone) ...[
          AdminHeading(inquiry.answer == null ? '처리' : '보낸 답변'),
          if (inquiry.answer case final answer?) AdminQuote(answer),
          if (by != null && at != null)
            AdminNote('$by 님이 ${pastText(at)}에 ${inquiry.answer == null ? '답변 없이 처리했어요' : '답변했어요'}.'),
        ] else
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppTextField(
              label: '답변',
              hint: '학생에게 보낼 답변을 적어 주세요',
              controller: _answer,
              maxLength: _maxAnswer,
              minLines: 5,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              onChanged: (_) => setState(() {}),
            ),
          ),
      ],
    );
  }
}
