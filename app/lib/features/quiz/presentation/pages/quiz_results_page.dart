import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart' show openInvited;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../quiz_labels.dart';
import 'quizzes_page.dart' show QuizEmpty;

/// 지난 결과. 함께 푼 방장의 것은 두 곳에 모두 나온다.
class QuizResultsPage extends ConsumerStatefulWidget {
  const QuizResultsPage({super.key});

  @override
  ConsumerState<QuizResultsPage> createState() => _QuizResultsPageState();
}

class _QuizResultsPageState extends ConsumerState<QuizResultsPage> {
  bool? _picked;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quizResultsProvider), all = async.isReloading ? null : async.value;
    // 만든 것이 없고 푼 것만 있으면 푼 것부터 보인다
    final isMade = _picked ?? (all == null || all.isEmpty || all.any((it) => it.isHost));
    final shown = [...?all?.where((it) => isMade ? it.isHost : it.myRank != null)];
    return BackScaffold(
      title: '지난 결과',
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: AppLineTabs(
              options: const [(true, '내가 만든 퀴즈'), (false, '내가 푼 퀴즈')],
              selected: isMade,
              onSelect: (isMade) => setState(() => _picked = isMade),
            ),
          ),
          if (all == null)
            Padding(
              padding: const EdgeInsets.all(AppSpace.s20),
              child: async.hasError && !async.isLoading
                  ? SectionFailed(
                      '지난 결과를 불러오지 못했어요. ${errorMessageOf(async.error!)}',
                      onRetry: () => ref.invalidate(quizResultsProvider),
                    )
                  : const Column(children: [SkeletonRow(), SkeletonRow(), SkeletonRow()]),
            )
          else if (shown.isEmpty)
            QuizEmpty(
              title: isMade ? '방을 열어 함께 풀어 보세요' : '퀴즈 방에서 함께 풀어 보세요',
              message: isMade ? '퀴즈가 끝나면 순위와 맞힌 비율이 여기에 쌓여요' : '퀴즈가 끝나면 내 답과 해설이 여기에 쌓여요',
              actionLabel: isMade ? '내 퀴즈 보기' : '코드로 들어가기',
              onAction: () => openInvited(context, quizzesPath),
            ),
          for (final past in shown) ...[
            _row(context, past, isMade),
            const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, QuizPast past, bool isMade) {
    final textTheme = Theme.of(context).textTheme;
    final about = isMade
        ? '${past.playerCount}명 · ${upTo(past.completedCount, past.questionCount)}'
        : '${past.playerCount}명 중 ${past.myRank}위 · ${past.completedCount}문제 중 ${past.myCorrectCount}개';
    return InkWell(
      onTap: () => context.push(quizResultPath(past.roomId, past.round)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
        child: Row(
          spacing: AppSpace.s14,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(keepWords(past.roomName), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                  Text(keepWords('${quizDay(past.finishedAt)} · $about'), style: textTheme.bodyMedium),
                ],
              ),
            ),
            LineIcon('M9 6l6 6-6 6', size: AppSpace.s20, color: context.colors.fgSubtle),
          ],
        ),
      ),
    );
  }
}
