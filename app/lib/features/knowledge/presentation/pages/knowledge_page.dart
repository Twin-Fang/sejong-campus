import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/message_view.dart';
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
  // 로그인이 바뀌면 라우터가 화면을 새로 만든다
  late final String _token = ref.read(sessionStoreProvider).token ?? '';
  Lens _lens = Lens.interest;
  Shape _shape = Shape.col;
  String? _selected;
  bool? _visible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    // 다른 탭이나 공지 상세에서 돌아오면 그 사이에 바뀐 저장을 다시 읽는다
    if (_visible == false && visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.invalidate(knowledgeProvider(_token));
        ref.invalidate(knowledgeDetailProvider);
      });
    }
    _visible = visible;
  }

  Future<void> _openSheet(String? id) async {
    setState(() => _selected = id);
    await showAppBottomSheet<void>(
      context,
      builder: (_) => KnowledgeSheet(
        token: _token,
        lens: _lens,
        initial: id,
        onPick: (picked) {
          if (mounted) setState(() => _selected = picked);
        },
      ),
    );
    if (mounted) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(knowledgeProvider(_token));
    if (state.hasError && !state.isLoading) {
      return MessageView(
        message: errorMessageOf(state.error!),
        actionLabel: '다시 시도하기',
        onAction: () => ref.invalidate(knowledgeProvider(_token)),
      );
    }
    final knowledge = state.value;
    if (knowledge == null) return const MessageView(message: '찾고 있어요');
    if (knowledge.notices.isEmpty) return _empty(context);
    return _graph(knowledge);
  }

  Widget _empty(BuildContext context) => MessageView(
    message: '저장하거나 열어 본 공지가 여기에 붙어요.\n공지를 하나 저장해 보세요. 마감과 낼 서류까지 모아 드릴게요.',
    actionLabel: '새로 올라온 공지 보기',
    onAction: () => context.go('/'),
  );

  Widget _graph(Knowledge knowledge) {
    final board = KnowledgeBoard.watch(
      ref,
      token: _token,
      knowledge: knowledge,
      lens: _lens,
      needDetails: _lens.needsDetail,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: _ViewSwitch(
            options: [for (final lens in Lens.values) (lens, lens.label)],
            selected: _lens,
            onSelect: (lens) => setState(() => _lens = lens),
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: context.colors.bgBasement,
            child: board.waiting
                ? const MessageView(message: '찾고 있어요')
                : ClipRect(
                    child: KnowledgeGraph(shape: _shape, board: board, selected: _selected, onPick: _pickOnGraph),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 132,
                child: _ViewSwitch(
                  options: [for (final shape in Shape.values) (shape, shape.label)],
                  selected: _shape,
                  onSelect: (shape) => setState(() => _shape = shape),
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

/// 보는 방법을 바꾸는 칸. 고른 칸은 검정으로 채운다.
class _ViewSwitch<T> extends StatelessWidget {
  const _ViewSwitch({required this.options, required this.selected, required this.onSelect});

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14);
    return Material(
      color: colors.bgNeutralWeak,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final (value, label) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  child: Material(
                    color: value == selected ? colors.fgNeutral : Colors.transparent,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect(value),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
                        // 글자를 크게 쓰는 기기에서 잘리지 않게 칸에 맞춰 줄인다
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: style?.copyWith(color: value == selected ? colors.bgDefault : colors.fgNeutral),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
