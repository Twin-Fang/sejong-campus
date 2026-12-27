import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/answer_feedback.dart';
import '../../domain/entities/answer_report_reason.dart';
import '../../domain/entities/search_answer.dart';
import '../providers/search_thread_provider.dart';
import 'answer_choice.dart';
import 'answer_feedback_bar.dart';
import 'answer_view.dart';
import 'report_sheet.dart';
import 'source_list.dart';
import 'waiting_dots.dart';

/// 묻고 답하기 한 번. 내가 물은 말은 오른쪽 말풍선, 답은 그 아래에 풀어서 그린다.
class TurnView extends StatefulWidget {
  const TurnView({
    super.key,
    required this.turn,
    required this.onRetry,
    required this.onReport,
    required this.onRate,
    required this.onChoose,
  });

  final SearchTurn turn;
  final VoidCallback onRetry;
  final Future<void> Function(AnswerReportReason reason) onReport;
  final Future<void> Function(AnswerFeedback feedback) onRate;
  final Future<void> Function(AnswerVersion version) onChoose;

  @override
  State<TurnView> createState() => _TurnViewState();
}

class _TurnViewState extends State<TurnView> {
  bool _reporting = false;

  Future<void> _report() async {
    final reason = await showReportSheet(context);
    if (reason == null || !mounted) return;
    setState(() => _reporting = true);
    String message;
    var kind = NoticeKind.done;
    try {
      await widget.onReport(reason);
      message = '신고했어요. 확인하고 고칠게요.';
    } catch (error) {
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    if (!mounted) return;
    setState(() => _reporting = false);
    showNotice(context, message, kind: kind);
  }

  Future<void> _choose(AnswerVersion version) async {
    await widget.onChoose(version);
    // 고르지 않은 답이 사라져 화면이 줄어드니, 남은 답을 처음부터 보이게 한다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, duration: AppMotion.of(context, AppMotion.normal));
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final askedAt = widget.turn.askedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (askedAt != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: Text(_askedLabel(askedAt), textAlign: TextAlign.end, style: textTheme.bodyMedium),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s10),
            decoration: BoxDecoration(
              color: colors.bgNeutralWeak,
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.bubble))
                  .copyWith(bottomRight: const Radius.circular(AppRadius.r2)),
            ),
            child: Text(widget.turn.question, style: textTheme.bodyLarge),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        ..._body(context),
      ],
    );
  }

  List<Widget> _body(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final message = textTheme.titleLarge?.copyWith(height: 1.55);
    final turn = widget.turn;
    final error = turn.error;
    if (error != null) {
      return [
        Text(errorMessageOf(error), style: message),
        // 400은 같은 질문을 다시 보내도 같아서 버튼을 두지 않는다
        if (error is! AppException || error.statusCode != 400) ...[
          const SizedBox(height: AppSpace.s12),
          AppButton(label: '다시 시도하기', neutral: true, onPressed: widget.onRetry),
        ],
      ];
    }
    final answer = turn.answer;
    if (answer == null) return const [WaitingDots(label: '찾고 있어요')];

    final historyId = turn.historyId;
    final alternative = turn.alternative;
    if (historyId != null && alternative != null) {
      return [AnswerChoice(historyId: historyId, current: answer, candidate: alternative, onChoose: _choose)];
    }
    final feedback = AnswerFeedbackBar(feedback: turn.feedback, onRate: widget.onRate);
    switch (answer.status) {
      case AnswerStatus.notFound:
        return [
          Text('찾지 못했어요.', style: message),
          const SizedBox(height: AppSpace.s8),
          Text('찾아본 방법: ${answer.searched.join(', ')}', style: textTheme.bodyMedium),
          if (historyId != null) feedback,
        ];
      case AnswerStatus.listOnly:
        return [
          Text(switch (answer.listReason) {
            ListReason.dailyLimit => '질문할 크레딧이 모자라요. 미션을 하면 크레딧을 더 받을 수 있어요. 지금은 관련 공지를 보여 드려요.',
            ListReason.budget => '지금은 답을 만들 수 없어요. 관련 공지 목록만 보여 드려요.',
          }, style: message),
          if (answer.listReason == ListReason.dailyLimit) ...[
            const SizedBox(height: AppSpace.s12),
            AppButton(label: '미션 보러 가기', neutral: true, onPressed: () => context.push('/credit')),
          ],
          const SizedBox(height: AppSpace.s8),
          answer.sources.isEmpty
              ? Text('관련 공지를 찾지 못했어요.', style: textTheme.bodyMedium)
              : SourceList(sources: answer.sources),
        ];
      case AnswerStatus.answered:
        return [
          AnswerView(answer: answer),
          if (historyId != null) feedback,
          if (turn.reported)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Text('신고한 답변이에요', style: textTheme.bodyMedium),
            )
          else if (historyId != null)
            Align(
              alignment: Alignment.centerLeft,
              child: AppLinkButton(label: '답변 신고하기', onPressed: _reporting ? null : _report),
            ),
        ];
    }
  }
}

// 서울 시각으로 "12월 23일 오후 3:05"
String _askedLabel(DateTime askedAt) {
  final at = askedAt.toUtc().add(const Duration(hours: 9));
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  return '${at.month}월 ${at.day}일 ${at.hour < 12 ? '오전' : '오후'} $hour:${'${at.minute}'.padLeft(2, '0')}';
}
