import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/answer_report_reason.dart';
import '../../domain/entities/search_answer.dart';
import '../providers/search_thread_provider.dart';
import 'marked_text.dart';
import 'report_sheet.dart';
import 'source_list.dart';
import 'waiting_dots.dart';

/// 묻고 답하기 한 번. 내가 물은 말은 오른쪽 말풍선, 답은 그 아래에 풀어서 그린다.
class TurnView extends StatefulWidget {
  const TurnView({super.key, required this.turn, required this.onRetry, required this.onReport});

  final SearchTurn turn;
  final VoidCallback onRetry;
  final Future<void> Function(AnswerReportReason reason) onReport;

  @override
  State<TurnView> createState() => _TurnViewState();
}

class _TurnViewState extends State<TurnView> {
  var _rowKeys = <GlobalKey>[];
  final _taps = <TapGestureRecognizer>[];
  int? _highlighted;
  bool _reporting = false;
  Timer? _flash;

  @override
  void dispose() {
    _flash?.cancel();
    _disposeTaps();
    super.dispose();
  }

  void _disposeTaps() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  // 출처 번호를 누르면 아래 그 출처 줄로 옮겨 가 잠깐 짚어 준다
  void _jump(int index) {
    final row = _rowKeys[index].currentContext;
    if (row != null) {
      Scrollable.ensureVisible(row, alignment: 0.5, duration: AppMotion.of(context, AppMotion.normal));
    }
    setState(() => _highlighted = index);
    _flash?.cancel();
    _flash = Timer(AppMotion.highlight, () => setState(() => _highlighted = null));
  }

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
    final colors = context.colors;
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

    if (_rowKeys.length != answer.sources.length) {
      _rowKeys = [for (final _ in answer.sources) GlobalKey()];
    }
    final sources = SourceList(sources: answer.sources, rowKeys: _rowKeys, highlighted: _highlighted);
    switch (answer.status) {
      case AnswerStatus.notFound:
        return [
          Text('찾지 못했어요.', style: message),
          const SizedBox(height: AppSpace.s8),
          Text('찾아본 방법: ${answer.searched.join(', ')}', style: textTheme.bodyMedium),
        ];
      case AnswerStatus.listOnly:
        return [
          Text(switch (answer.listReason) {
            ListReason.dailyLimit => '질문할 크레딧이 모자라요. 내일 들어오면 크레딧을 받을 수 있어요. 지금은 관련 공지를 보여 드려요.',
            ListReason.budget => '지금은 답을 만들 수 없어요. 관련 공지 목록만 보여 드려요.',
          }, style: message),
          const SizedBox(height: AppSpace.s8),
          answer.sources.isEmpty ? Text('관련 공지를 찾지 못했어요.', style: textTheme.bodyMedium) : sources,
        ];
      case AnswerStatus.answered:
        _disposeTaps();
        final heading = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold, color: colors.fgSubtle);
        final marked = TextStyle(fontWeight: AppFont.bold, backgroundColor: colors.bgBrandWeak);
        final numbers = {for (final (index, source) in answer.sources.indexed) source.sid: index};
        List<InlineSpan> spans(String text) => [
          for (final piece in splitWhen(text)) TextSpan(text: keepWords(piece.text), style: piece.mark ? marked : null),
        ];
        return [
          Wrap(
            spacing: AppSpace.s16,
            children: [for (final step in answer.steps) Text('${step.label} · ${step.count}건', style: heading)],
          ),
          const SizedBox(height: AppSpace.s12),
          for (final (index, sentence) in answer.sentences.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s12),
              child: Text.rich(
                TextSpan(
                  children: [
                    ...spans(sentence.text),
                    for (final number in sentence.sources.map((sid) => numbers[sid]).nonNulls) _citation(number),
                  ],
                ),
                style: message?.copyWith(fontWeight: index == 0 ? AppFont.bold : AppFont.regular),
              ),
            ),
          if (answer.nextAction.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: AppSpace.s8),
              padding: const EdgeInsets.only(left: AppSpace.s14),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: colors.fgBrand, width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s4,
                children: [
                  Text('다음에 할 일', style: heading),
                  Text.rich(TextSpan(children: spans(answer.nextAction)), style: textTheme.bodyLarge),
                ],
              ),
            ),
          const SizedBox(height: AppSpace.s20),
          Text('출처', style: heading),
          sources,
          if (turn.reported)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: Text('신고한 답변이에요', style: textTheme.bodyMedium),
            )
          else if (turn.historyId != null)
            Align(
              alignment: Alignment.centerLeft,
              child: AppLinkButton(label: '답변 신고하기', onPressed: _reporting ? null : _report),
            ),
        ];
    }
  }

  InlineSpan _citation(int index) {
    final tap = TapGestureRecognizer()..onTap = () => _jump(index);
    _taps.add(tap);
    return TextSpan(
      // 번호만 다음 줄로 떨어지지 않게 줄이 안 바뀌는 빈칸으로 붙인다
      text: '\u2060\u00A0${index + 1}\u00A0',
      semanticsLabel: '출처 ${index + 1}',
      recognizer: tap,
      style: TextStyle(fontSize: AppFont.s14, fontWeight: AppFont.bold, color: context.colors.fgBrand),
    );
  }
}

// 서울 시각으로 "12월 23일 오후 3:05"
String _askedLabel(DateTime askedAt) {
  final at = askedAt.toUtc().add(const Duration(hours: 9));
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  return '${at.month}월 ${at.day}일 ${at.hour < 12 ? '오전' : '오후'} $hour:${'${at.minute}'.padLeft(2, '0')}';
}
