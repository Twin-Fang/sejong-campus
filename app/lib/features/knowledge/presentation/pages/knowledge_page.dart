import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/app_segment.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../notice/presentation/widgets/interest_rays.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_board.dart';
import '../providers/knowledge_provider.dart';
import '../widgets/knowledge_graph.dart';
import '../widgets/knowledge_sheet.dart';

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
      if (next.hasError && !next.isLoading && _shown != null) showNotice(context, errorMessageOf(next.error!));
    });
    final state = ref.watch(knowledgeProvider);
    const searching = MessageView(message: '찾고 있어요');
    final body = state.when(
      data: (knowledge) => _content(_shown = knowledge),
      error: (error, _) {
        if (_shown case final shown?) return _content(shown);
        // 다시 시도하는 동안에도 눌린 것을 알 수 있게 한다
        if (state.isLoading) return searching;
        return MessageView(
          message: errorMessageOf(error),
          actionLabel: '다시 시도하기',
          onAction: () => ref.invalidate(knowledgeProvider),
        );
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
            _title(),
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

  Widget _title() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('내 브레인', style: Theme.of(context).textTheme.headlineMedium),
        Text('저장하고 열어 본 공지가 여기서 이어져요.', style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );

  Widget _graph(Knowledge knowledge) {
    final board = KnowledgeBoard.watch(ref, knowledge: knowledge, lens: _lens, needDetails: _lens.needsDetail);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s16, 0, AppSpace.s16, AppSpace.s8),
          child: AppSegment(
            options: [for (final lens in Lens.values) (lens, lens.label)],
            selected: _lens,
            onSelect: (lens) => setState(() {
              _lens = lens;
              _selected = null;
            }),
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: context.colors.bgBasement,
            child: board.waiting
                ? const MessageView(message: '찾고 있어요')
                : ClipRect(
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.normal),
                      child: KnowledgeGraph(
                        key: ValueKey((_shape, _lens)),
                        shape: _shape,
                        board: board,
                        selected: _selected,
                        onPick: _pickOnGraph,
                      ),
                    ),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s8, AppSpace.s16, AppSpace.s20),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              SizedBox(
                width: 132,
                child: AppSegment(
                  options: [for (final shape in Shape.values) (shape, shape.label)],
                  selected: _shape,
                  onSelect: (shape) => setState(() {
                    _shape = shape;
                    _selected = null;
                  }),
                ),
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
