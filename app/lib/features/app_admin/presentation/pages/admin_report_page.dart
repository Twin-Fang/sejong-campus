import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/admin_report.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_files.dart';
import '../widgets/admin_parts.dart';
import 'admin_applications_page.dart' show showReasonSheet;

extension ReportText on AdminReport {
  /// 목록에 보일 한 줄.
  String get headline => title.isNotEmpty
      ? title
      : content.isNotEmpty
      ? content
      : files.isEmpty
      ? '내용이 비어 있어요'
      : '사진이나 파일 ${files.length}개';

  /// 처리한 결과.
  String get outcome => switch (kind) {
    ReportKind.answer => isDismissed ? '문제없음으로 뒀어요' : '처리했어요',
    ReportKind.exam => '삭제했어요',
    _ when isDeleted => '학생이 지웠어요',
    _ => isHidden ? _hidden : '보이고 있어요',
  };

  String get _hide => isQuizRoom ? '방 닫기' : (kind == ReportKind.profile ? '가리기' : '숨기기');
  String get _hidden => isQuizRoom ? '방을 닫았어요' : (kind == ReportKind.profile ? '가렸어요' : '숨겼어요');

  String get _authorLabel => switch (kind) {
    _ when account != null => '실제로 올린 학생',
    ReportKind.chat => '보낸 학생',
    ReportKind.exam => '판매자',
    ReportKind.answer => '질문한 학생',
    ReportKind.profile => '학생',
    ReportKind.quiz => isQuizRoom ? '방을 연 학생' : '만든 학생',
    _ => '글쓴 학생',
  };
}

/// 신고 하나를 보고 숨기거나 문제없음으로 둔다. 숨긴 것은 알림에서 바로 되돌린다.
class AdminReportPage extends ConsumerStatefulWidget {
  const AdminReportPage({super.key, required this.report});

  final AdminReport report;

  @override
  ConsumerState<AdminReportPage> createState() => _AdminReportPageState();
}

class _AdminReportPageState extends ConsumerState<AdminReportPage> with AdminAction {
  AdminReport get _report => widget.report;

  Future<void> _handle(
    ReportAction action,
    String done, {
    String? undoLabel,
    String undone = '',
    String? reason,
  }) async {
    final container = ProviderScope.containerOf(context), report = _report;
    final repository = ref.read(adminRepositoryProvider);
    final handled = await run(() => repository.handleReport(report, action, reason: reason));
    refreshAdminWork(container);
    if (!handled || !mounted) return;
    // 이 화면을 닫은 뒤에도 알림에서 되돌릴 수 있게 알림이 뜨는 자리를 먼저 잡아 둔다
    final root = Navigator.of(context, rootNavigator: true).context;
    showNotice(
      context,
      done,
      kind: action == ReportAction.restore ? NoticeKind.undone : NoticeKind.done,
      actionLabel: undoLabel,
      onAction: undoLabel == null
          ? null
          : () async {
              try {
                await repository.handleReport(report, ReportAction.restore);
                if (root.mounted) showNotice(root, undone, kind: NoticeKind.undone);
              } catch (_) {
                if (root.mounted) showErrorNotice(root, '되돌리지 못했어요. 신고에서 다시 시도해 주세요.');
              }
              refreshAdminWork(container);
            },
    );
    context.pop();
  }

  /// 까닭을 적고 퀴즈를 숨기거나 방을 닫는다. 까닭은 만든 학생에게 보인다.
  Future<void> _hideQuiz() async {
    final isRoom = _report.isQuizRoom;
    final reason = await showReasonSheet(
      context,
      title: isRoom ? '방을 닫을까요?' : '퀴즈를 숨길까요?',
      message: isRoom ? '닫은 방은 다시 열 수 없어요. 적은 까닭은 방장에게 그대로 보여요.' : '이 퀴즈로 열린 방도 함께 닫아요. 적은 까닭은 만든 학생에게 그대로 보여요.',
      label: '까닭',
      hint: '예: 다른 학생을 놀리는 내용이 있어요',
      action: _report._hide,
      maxLength: 100,
    );
    if (reason == null || !mounted) return;
    await _handle(
      ReportAction.hide,
      _report._hidden,
      reason: reason,
      undoLabel: isRoom ? null : '다시 보이기',
      undone: '다시 보여요',
    );
  }

  List<Widget> _footer() {
    final AdminReport(:kind, :isHandled, :isHidden, :isDeleted) = _report;
    final isAnswer = kind == ReportKind.answer, isExam = kind == ReportKind.exam;
    void dismiss() => _handle(ReportAction.dismiss, isDeleted ? '신고를 확인했어요' : '문제없음으로 뒀어요');
    if (isHandled) {
      final label = isAnswer ? '처리 전으로 돌리기' : '다시 보이기';
      if (!isAnswer && (isExam || isDeleted || !isHidden || _report.isQuizRoom)) return const [];
      return [
        AppButton(
          label: label,
          neutral: true,
          onPressed: isBusy ? null : () => _handle(ReportAction.restore, isAnswer ? '처리 전으로 돌렸어요' : '다시 보여요'),
        ),
      ];
    }
    final fine = AppButton(label: isDeleted ? '신고 확인하기' : '문제없음', neutral: true, onPressed: isBusy ? null : dismiss);
    if (isDeleted || isHidden && (isExam || kind == ReportKind.quiz)) return [fine];
    return [
      ButtonPair(
        side: fine,
        main: AppButton(
          label: isAnswer ? '처리했어요' : _report._hide,
          onPressed: isBusy
              ? null
              : kind == ReportKind.quiz
              ? _hideQuiz
              : () => _handle(
                  ReportAction.hide,
                  isAnswer ? '처리했어요' : _report._hidden,
                  undoLabel: isAnswer ? '되돌리기' : '다시 보이기',
                  undone: isAnswer ? '처리 전으로 돌렸어요' : '다시 보여요',
                ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AdminReport(:kind, :title, :content, :suspension, :reasons, :handledBy, :handledAt) = _report;
    return AdminScaffold(
      title: '${kind.label} 신고',
      footer: _footer(),
      children: [
        AdminNote('${_report.place} · ${pastText(_report.createdAt)}${_report.isDeleted ? ' · 학생이 지웠어요' : ''}'),
        if (_report.avatar case final avatar?)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AvatarImage(avatar, size: AppSize.avatarRow),
            ),
          ),
        if (title.isNotEmpty) AdminQuote(title, isStrong: true),
        if (kind == ReportKind.chat) _Nearby(report: _report) else if (content.isNotEmpty) AdminQuote(content),
        AdminFiles(_report.files),
        AdminFacts([
          if (_report.account case final account?) (label: '공식 계정', value: account, note: ''),
          personFact(_report._authorLabel, _report.author, _report.authorNote),
          if (suspension != null) (label: '이용 제한', value: suspension.now, note: suspension.past),
        ]),
        const SizedBox(height: AppSpace.s8),
        const SectionGap(),
        AdminHeading('신고 ${reasons.length}건'),
        for (final reason in reasons) _Reason(reason: reason, kind: kind),
        if (kind == ReportKind.exam && !_report.isHandled)
          AdminNote('${_report.isHidden ? '지금은 숨겨 뒀어요. ' : ''}크레딧을 돌려주는 삭제 확정은 웹에서 할 수 있어요.'),
        if (_report.isHandled && handledBy != null && handledAt != null)
          AdminNote('$handledBy 님이 ${pastText(handledAt)}에 처리했어요. ${_report.outcome}'),
      ],
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason({required this.reason, required this.kind});

  final ReportReason reason;
  final ReportKind kind;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ReportReason(:label, :detail, :at, :by) = reason;
    final isTakedown = label == '저작권 삭제 요청';
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(keepWords(label), style: textTheme.bodyLarge),
            Text(keepWords([if (detail.isNotEmpty) detail, pastText(at)].join(' · ')), style: textTheme.bodyMedium),
            // AI 답변은 질문한 학생이 신고한다
            if (kind != ReportKind.answer)
              Text('${isTakedown ? '요청한 사람' : '신고한 학생'} ${by ?? '탈퇴한 학생'}', style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// 신고된 메시지와 앞뒤 대화. 신고된 학생의 것은 왼쪽에, 신고된 메시지는 테두리를 둘러 보인다.
class _Nearby extends ConsumerWidget {
  const _Nearby({required this.report});

  final AdminReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminNearbyProvider(report.id)), found = async.value;
    final text = report.content.isEmpty ? '사진이나 파일 ${report.files.length}개' : report.content;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          for (final message in found?.before ?? const <NearbyMessage>[]) _Bubble(message),
          _Bubble((text: text, isReported: true), isTarget: true),
          for (final message in found?.after ?? const <NearbyMessage>[]) _Bubble(message),
          if (found == null)
            async.hasError && !async.isLoading
                ? SectionFailed('앞뒤 대화를 불러오지 못했어요.', onRetry: () => ref.invalidate(adminNearbyProvider(report.id)))
                : const SkeletonLine(.5, height: 40),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.message, {this.isTarget = false});

  final NearbyMessage message;
  final bool isTarget;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: isTarget ? '신고된 메시지' : (message.isReported ? '신고된 학생' : '다른 학생'),
      child: Align(
        alignment: message.isReported ? Alignment.centerLeft : Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: .8,
          child: Align(
            alignment: message.isReported ? Alignment.centerLeft : Alignment.centerRight,
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s10),
              decoration: BoxDecoration(
                color: isTarget ? null : colors.bgNeutralWeak,
                border: isTarget ? Border.all(color: colors.fgBrand, width: 1.5) : null,
                borderRadius: BorderRadius.circular(AppRadius.r4),
              ),
              child: Text(message.text, style: Theme.of(context).textTheme.bodyLarge),
            ),
          ),
        ),
      ),
    );
  }
}
