import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../notice/presentation/widgets/interest_rays.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_board.dart';
import '../providers/knowledge_provider.dart';
import '../widgets/failed_notices.dart';
import '../widgets/knowledge_graph.dart';
import '../widgets/knowledge_sheet.dart';

const _shapeButtonSize = 56.0; // 옆의 주 버튼과 같은 높이

class KnowledgePage extends ConsumerStatefulWidget {
  const KnowledgePage({super.key});

  @override
  ConsumerState<KnowledgePage> createState() => _KnowledgePageState();
}

class _KnowledgePageState extends ConsumerState<KnowledgePage> {
  Lens _lens = Lens.interest;
  Shape _shape = Shape.col;
  String? _selected;

  /// 떠 있는 바텀시트. 다른 화면으로 가면 닫는다.
  Route<void>? _sheet;

  /// 탭을 떠난 동안에는 내 정보가 바뀌었을 수 있어, 돌아오면 공지 상세를 모두 다시 받는다.
  bool _left = false;

  /// 다시 받지 못하면 보던 것을 둔다. 로그인이 바뀌면 화면이 새로 만들어져 비워진다.
  Knowledge? _shown;

  @override
  void initState() {
    super.initState();
    // 홈이 앞서 받아 둔 저장 목록은 오래됐을 수 있어 다시 받는다. 지금 처음 받는 중이면 그대로 둔다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !ref.read(savesProvider).isLoading) ref.invalidate(savesProvider);
    });
  }

  @override
  void dispose() {
    // 화면을 정리하는 중에는 시트를 치울 수 없어 이 프레임이 끝나고 닫는다
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeSheet());
    super.dispose();
  }

  void _closeSheet() {
    final sheet = _sheet;
    _sheet = null;
    if (sheet != null && sheet.isActive) sheet.navigator!.removeRoute(sheet);
  }

  void _leave() {
    _left = true;
    _closeSheet();
  }

  void _refetch() {
    ref.invalidate(knowledgeProvider);
    ref.invalidate(savesProvider);
    // 공지 상세만 보고 돌아왔으면 본 공지만 다시 받는다
    if (_left) {
      ref.invalidate(knowledgeDetailProvider);
    } else if (_selected case final id?) {
      ref.invalidate(knowledgeDetailProvider(id));
    }
    _left = false;
  }

  Future<void> _openSheet(String? id) async {
    setState(() => _selected = id);
    await showAppBottomSheet<void>(
      context,
      builder: (sheetContext) {
        _sheet = ModalRoute.of(sheetContext);
        return KnowledgeSheet(
          lens: _lens,
          initial: id,
          onPick: (picked) {
            if (mounted) setState(() => _selected = picked);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(knowledgeProvider, (_, next) {
      if (next.hasError && !next.isLoading && _shown != null) showErrorNotice(context, errorMessageOf(next.error!));
    });
    final state = ref.watch(knowledgeProvider);
    const searching = MessageView(message: '찾고 있어요');
    final body = state.when(
      data: (knowledge) => _content(_shown = knowledge),
      error: (error, _) {
        if (_shown case final shown?) return _content(shown);
        // 다시 시도하는 동안에도 눌린 것을 알 수 있게 한다
        if (state.isLoading) return searching;
        return MessageView.error(error, onRetry: () => ref.invalidate(knowledgeProvider));
      },
      loading: () => searching,
    );
    return RefetchOnReturn(path: '/knowledge', onReturn: _refetch, onLeave: _leave, child: body);
  }

  Widget _content(Knowledge knowledge) => knowledge.notices.isEmpty ? _empty(knowledge) : _graph(knowledge);

  // 아직 공지가 없어도 고른 분야는 이어서 보여 준다
  Widget _empty(Knowledge knowledge) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: ListView(
          children: [
            _about(),
            const SizedBox(height: AppSpace.s24),
            if (knowledge.groups.isNotEmpty)
              InterestRays(
                categories: [for (final group in knowledge.groups) group.category],
                onPick: (category) => context.push('/notices', extra: category),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.s20),
              child: Text(
                keepWords('공지를 저장하면 여기에 이어져요.\n마감과 낼 서류까지 모아 드릴게요.'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
        child: AppButton(label: '새로 올라온 공지 보기', onPressed: () => context.push('/notices')),
      ),
    ],
  );

  Widget _about() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
    child: Text('저장하고 열어 본 공지가 여기서 이어져요.', style: Theme.of(context).textTheme.bodyMedium),
  );

  Widget _graph(Knowledge knowledge) {
    final board = KnowledgeBoard.watch(ref, knowledge: knowledge, lens: _lens, needDetails: _lens.needsDetail);
    final allFailed = board.errors.length == knowledge.notices.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _about(),
        AppLineTabs(
          options: [for (final lens in Lens.values) (lens, lens.label)],
          selected: _lens,
          onSelect: (lens) => setState(() {
            _lens = lens;
            _selected = null;
          }),
        ),
        if (!board.waiting && !allFailed && board.errors.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: FailedNotices(board),
          ),
        Expanded(
          child: ColoredBox(
            color: context.colors.bgBasement,
            child: board.waiting || (allFailed && board.retrying)
                ? const MessageView(message: '찾고 있어요')
                : allFailed
                ? MessageView.error(
                    board.errors.values.first,
                    title: '공지를 불러오지 못했어요',
                    onRetry: () => retryFailed(ref, board),
                  )
                : ClipRect(
                    child: KnowledgeGraph(shape: _shape, board: board, selected: _selected, onPick: _pickOnGraph),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s8, AppSpace.s16, AppSpace.s20),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              _ShapeButton(
                next: _shape == Shape.net ? Shape.col : Shape.net,
                onSelect: (shape) => setState(() {
                  _shape = shape;
                  _selected = null;
                }),
              ),
              Expanded(
                child: AppButton(label: '모아서 보기', onPressed: () => _openSheet(null)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 빈 곳을 누르면 고른 것만 푼다
  void _pickOnGraph(String? id) {
    if (id == null) {
      setState(() => _selected = null);
    } else {
      _openSheet(id);
    }
  }
}

/// 그래프를 다른 모양으로 바꾸는 버튼. 누르면 바뀔 모양을 그림으로 보여 준다.
class _ShapeButton extends StatelessWidget {
  const _ShapeButton({required this.next, required this.onSelect});

  final Shape next;
  final ValueChanged<Shape> onSelect;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: '${next.label} 모양으로 보기',
      onPressed: () {
        AppHaptics.select();
        onSelect(next);
      },
      style: IconButton.styleFrom(
        fixedSize: const Size.square(_shapeButtonSize),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
        side: BorderSide(color: context.colors.strokeWeak),
      ),
      icon: LineIcon(switch (next) {
        Shape.net =>
          'M9.5 5a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0M2.5 18a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0'
              'M16.5 18a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0M10.8 7.2 6.2 15.8M13.2 7.2l4.6 8.6M7.5 18h9',
        Shape.col => 'M2.5 12a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0M7.5 12H19M12 5v14M12 5h7M12 19h7',
      }),
    );
  }
}
