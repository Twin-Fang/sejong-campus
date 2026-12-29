import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../quiz_labels.dart';
import '../widgets/quiz_answers.dart';
import '../widgets/quiz_parts.dart';
import '../widgets/quiz_photo.dart';

const _firstRanks = 8;
const _photoHeight = 180.0;

/// 지난 결과 하나. 만든 사람은 문제마다 맞힌 비율을, 푼 사람은 내 답과 해설을 본다.
class QuizResultPage extends ConsumerWidget {
  const QuizResultPage({super.key, required this.roomId, required this.round});

  final String roomId;
  final String round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = quizResultProvider((roomId: roomId, round: round)), async = ref.watch(provider);
    return BackScaffold(
      title: async.value?.roomName ?? '지난 결과',
      body: QuizLoaded(
        value: async,
        missing: '지난 결과를 찾지 못했어요',
        failed: '지난 결과를 불러오지 못했어요',
        onRetry: () => ref.invalidate(provider),
        builder: _Result.new,
      ),
    );
  }
}

class _Result extends StatefulWidget {
  const _Result(this.result);

  final QuizResult result;

  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> {
  bool _showsRanks = false, _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final QuizResult(:isHost, :ranking, :questions, :playerCount) = result;
    final textTheme = Theme.of(context).textTheme, stopped = stoppedText(result.finish);
    final mine = ranking.where((it) => it.isMe).firstOrNull;
    final correct = ranking.fold(0, (sum, it) => sum + it.correctCount);
    final average = (ranking.isEmpty ? 0 : correct / ranking.length).toStringAsFixed(1);
    final more = ranking.length - _firstRanks;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s32),
      children: [
        Text(
          keepWords(
            [
              quizDay(result.finishedAt),
              '$playerCount명',
              upTo(result.completedCount, result.questionCount),
              if (isHost) '한 사람이 평균 $average개를 맞혔어요',
            ].join(' · '),
          ),
          style: textTheme.bodyMedium,
        ),
        if (stopped.isNotEmpty) Text(keepWords(stopped), style: textTheme.bodyMedium),
        if (mine != null) QuizMyRank(mine: mine, playerCount: playerCount),
        const SizedBox(height: AppSpace.s8),
        AppLineTabs(
          options: [(false, isHost ? '문제' : '내 답과 해설'), (true, '순위')],
          selected: _showsRanks,
          onSelect: (showsRanks) => setState(() => _showsRanks = showsRanks),
        ),
        if (!_showsRanks)
          for (final question in questions) ...[isHost ? _Asked(question) : _Solved(question), const Divider()]
        else ...[
          QuizRanks(_showsAll ? ranking : [...ranking.take(_firstRanks)]),
          if (!_showsAll && more > 0) ...[
            const SizedBox(height: AppSpace.s12),
            AppButton(label: '$more명 더 보기', neutral: true, onPressed: () => setState(() => _showsAll = true)),
          ],
        ],
      ],
    );
  }
}

/// 방장이 보는 문제. 누르면 답마다 고른 비율과 해설이 펼쳐진다.
class _Asked extends StatefulWidget {
  const _Asked(this.question);

  final QuizReveal question;

  @override
  State<_Asked> createState() => _AskedState();
}

class _AskedState extends State<_Asked> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final question = widget.question, counts = question.counts!, textTheme = Theme.of(context).textTheme;
    final rate = counts.players == 0 ? 0.0 : counts.correct / counts.players;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _isOpen,
            child: InkWell(
              onTap: () => setState(() => _isOpen = !_isOpen),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${question.number}번 · ${question.kind.label}', style: textTheme.bodyMedium),
                    Text(keepWords(question.text), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s16)),
                    const SizedBox(height: AppSpace.s10),
                    Row(
                      spacing: AppSpace.s10,
                      children: [
                        Expanded(
                          child: QuizBar(value: rate, color: context.colors.fgNeutral, height: 10),
                        ),
                        Text(
                          '${(rate * 100).round()}%',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: AppFont.extraBold,
                            color: context.colors.fgNeutral,
                          ),
                        ),
                        Text('${counts.players}명 중 ${counts.correct}명', style: textTheme.bodyMedium),
                        RotatedBox(quarterTurns: _isOpen ? 2 : 0, child: const LineIcon(downPath, size: 18)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_isOpen) ...[
          if (question.imagePath case final path?) ...[
            QuizPhoto(path, height: _photoHeight),
            const SizedBox(height: AppSpace.s14),
          ],
          QuizOutcome(question: question, counts: counts),
          QuizExplanation(question.explanation),
          const SizedBox(height: AppSpace.s16),
        ],
      ],
    );
  }
}

/// 참여자가 보는 문제.
class _Solved extends StatelessWidget {
  const _Solved(this.question);

  final QuizReveal question;

  @override
  Widget build(BuildContext context) {
    final QuizReveal(:number, :imagePath, :myAnswer, :isMyAnswerRight, :myMillis) = question;
    final colors = context.colors, textTheme = Theme.of(context).textTheme, isRight = isMyAnswerRight == true;
    final verdict = isRight ? '맞혔어요' : (myAnswer == null ? '답을 내지 않았어요' : '아쉬워요');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: '$number번 · ',
              children: [
                TextSpan(
                  text: verdict,
                  style: TextStyle(fontWeight: AppFont.bold, color: isRight ? colors.fgPositive : null),
                ),
                if (myMillis != null) TextSpan(text: ' · ${secondsText(myMillis)}'),
              ],
            ),
            style: textTheme.bodyMedium,
          ),
          Text(keepWords(question.text), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s16)),
          if (imagePath != null) ...[const SizedBox(height: AppSpace.s12), QuizPhoto(imagePath, height: _photoHeight)],
          const SizedBox(height: AppSpace.s10),
          if (myAnswer != null) _fact(context, '내 답', sayAnswer(question, myAnswer)),
          _fact(context, '정답', sayAnswers(question), color: colors.fgPositive),
          QuizExplanation(question.explanation),
        ],
      ),
    );
  }

  Widget _fact(BuildContext context, String label, String value, {Color? color}) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15);
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 52, child: Text(label, style: style)),
          Expanded(
            child: Text(
              keepWords(value),
              style: style?.copyWith(fontWeight: AppFont.bold, color: color ?? context.colors.fgNeutral),
            ),
          ),
        ],
      ),
    );
  }
}
