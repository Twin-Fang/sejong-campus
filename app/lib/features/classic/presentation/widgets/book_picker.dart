import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/widgets/step_bar.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/classic.dart';
import '../classic_labels.dart';
import '../providers/classic_data_providers.dart';
import 'picked_bar.dart';

/// 책 고르기. 영역마다 10~36권이라 덜 채운 영역부터 보이고, 검색은 모든 영역에서 찾는다.
class BookPicker extends ConsumerStatefulWidget {
  const BookPicker({
    super.key,
    required this.areas,
    required this.books,
    required this.area,
    required this.query,
    required this.picked,
    required this.onArea,
    required this.onPick,
    required this.onNext,
  });

  final List<ClassicArea> areas;
  final AsyncValue<List<ClassicBook>> books;
  final String? area;
  final TextEditingController query;
  final ClassicBook? picked;
  final ValueChanged<String> onArea;
  final ValueChanged<ClassicBook?> onPick;
  final VoidCallback onNext;

  @override
  ConsumerState<BookPicker> createState() => _BookPickerState();
}

class _BookPickerState extends ConsumerState<BookPicker> {
  final _scroll = ScrollController();
  final _title = GlobalKey();
  bool _showBlocked = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // 목록이 바뀌면 검색창이 위에 붙은 자리에서 목록의 처음을 보인다
  void _toListTop() {
    if (_scroll.hasClients) _scroll.jumpTo(min(_scroll.offset, _title.currentContext?.size?.height ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final picked = widget.picked;
    final searching = widget.query.text.trim().isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            // 날짜에서 뒤로 오면 보던 자리로 돌아간다
            key: const PageStorageKey('classic-books'),
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  key: _title,
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s20,
                    children: [
                      const StepBar(step: 1, total: 3),
                      Text(keepWords('어떤 책으로 볼까요?'), style: Theme.of(context).textTheme.headlineMedium),
                    ],
                  ),
                ),
              ),
              PinnedHeaderSliver(
                child: ColoredBox(
                  color: context.colors.bgDefault,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s14, AppSpace.s20, AppSpace.s8),
                        child: _search(),
                      ),
                      if (!searching && widget.areas.isNotEmpty) _tabs(context),
                    ],
                  ),
                ),
              ),
              ...widget.books.hasValue && !widget.books.isReloading
                  ? _list(context, widget.books.requireValue, searching)
                  : [
                      SliverPadding(
                        padding: const EdgeInsets.all(AppSpace.s20),
                        sliver: SliverToBoxAdapter(
                          child: Loadable(
                            value: widget.books,
                            onRetry: () => ref.invalidate(classicBooksProvider),
                            builder: (_) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ],
              const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s32)),
            ],
          ),
        ),
        if (picked != null)
          PickedBar(
            title: picked.title,
            detail: [?picked.author, picked.state == BookState.retry ? '이번이 마지막 기회예요' : '두 번까지 볼 수 있어요'].join(' · '),
            action: '날짜 고르기',
            onNext: widget.onNext,
          ),
      ],
    );
  }

  Widget _search() {
    void changed() {
      setState(() {});
      _toListTop();
    }

    return Stack(
      alignment: Alignment.centerRight,
      children: [
        Semantics(
          label: '책이나 저자 검색',
          child: AppTextField(
            hint: '책이나 저자를 찾아보세요',
            controller: widget.query,
            textInputAction: TextInputAction.search,
            onChanged: (_) => changed(),
          ),
        ),
        if (widget.query.text.isNotEmpty)
          IconButton(
            tooltip: '검색어 지우기',
            onPressed: () {
              widget.query.clear();
              changed();
            },
            icon: LineIcon('M7 7l10 10M17 7L7 17', size: AppSpace.s20, color: context.colors.fgSubtle),
          ),
      ],
    );
  }

  Widget _tabs(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    // 네 칸이 좁아 글자를 더 키우면 잘린다
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.strokeWeak)),
      ),
      child: Row(
        children: [
          for (final area in widget.areas)
            Expanded(
              child: Semantics(
                button: true,
                selected: area.name == widget.area,
                label: '${area.name}, ${area.left > 0 ? '${area.left}권 남음' : '다 채움'}',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () {
                    AppHaptics.select();
                    widget.onArea(area.name);
                    _toListTop();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: area.name == widget.area ? colors.fgNeutral : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          areaLabel(area.name),
                          textScaler: scaler,
                          style: textTheme.labelLarge?.copyWith(
                            color: area.name == widget.area ? colors.fgNeutral : colors.fgSubtle,
                          ),
                        ),
                        Text(
                          area.left > 0 ? '${area.left}권 남음' : '다 채움',
                          textScaler: scaler,
                          style: TextStyle(
                            fontSize: AppFont.s13,
                            fontWeight: AppFont.semibold,
                            color: area.left > 0 ? colors.fgBrand : colors.fgSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _list(BuildContext context, List<ClassicBook> books, bool searching) {
    if (searching) {
      final found = searchBooks(books, widget.query.text);
      if (found.isEmpty) {
        return const [
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s40),
            sliver: SliverToBoxAdapter(child: MutedText('맞는 책을 찾지 못했어요.\n다른 제목이나 저자로 찾아보세요.', center: true)),
          ),
        ];
      }
      return [_heading('${found.length}권을 찾았어요'), _rows(found, withArea: true)];
    }
    final rows = sortByTitle(books.where((book) => book.area == widget.area));
    final retry = rows.where((book) => book.state == BookState.retry).toList();
    final fresh = rows.where((book) => book.state == BookState.fresh).toList();
    final blocked = rows.where((book) => !book.isPickable).toList();
    final filled = widget.areas.any((area) => area.name == widget.area && area.left == 0);
    return [
      if (filled)
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
          sliver: SliverToBoxAdapter(child: MutedText('이 영역은 다 채웠어요. 더 합격해도 인증 권수는 늘지 않아요.')),
        ),
      if (retry.isNotEmpty) ...[_heading('한 번 더 볼 수 있어요', hot: true), _rows(retry)],
      if (fresh.isNotEmpty) ...[_heading('처음 보는 책 ${fresh.length}권'), _rows(fresh)],
      if (blocked.isNotEmpty) ...[
        const SliverPadding(
          padding: EdgeInsets.only(top: AppSpace.s20),
          sliver: SliverToBoxAdapter(child: SectionGap()),
        ),
        SliverToBoxAdapter(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            title: Text(
              keepWords('지금 고를 수 없는 책 ${blocked.length}권'),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
            ),
            trailing: LineIcon(
              _showBlocked ? 'M6 15l6-6 6 6' : 'M6 9l6 6 6-6',
              size: AppSpace.s20,
              color: context.colors.fgSubtle,
            ),
            onTap: () => setState(() => _showBlocked = !_showBlocked),
          ),
        ),
        if (_showBlocked) _rows(blocked),
      ],
    ];
  }

  Widget _heading(String text, {bool hot = false}) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: AppFont.s14, color: hot ? context.colors.fgBrand : context.colors.fgSubtle),
        ),
      ),
    ),
  );

  Widget _rows(List<ClassicBook> books, {bool withArea = false}) => SliverList.builder(
    itemCount: books.length,
    itemBuilder: (_, i) => _BookRow(
      book: books[i],
      selected: books[i].code == widget.picked?.code,
      withArea: withArea,
      onTap: () => widget.onPick(books[i].code == widget.picked?.code ? null : books[i]),
    ),
  );
}

class _BookRow extends StatelessWidget {
  const _BookRow({required this.book, required this.selected, required this.withArea, required this.onTap});

  final ClassicBook book;
  final bool selected;
  final bool withArea;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final enabled = book.isPickable;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: selected,
        child: Material(
          color: selected ? colors.bgBrandWeak : Colors.transparent,
          child: InkWell(
            onTap: enabled
                ? () {
                    AppHaptics.select();
                    onTap();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          keepWords(book.title),
                          style: textTheme.bodyLarge?.copyWith(color: enabled ? null : colors.fgSubtle),
                        ),
                        Text(
                          keepWords([?book.author, if (withArea) book.area, ?bookNote(book)].join(' · ')),
                          style: textTheme.bodyMedium?.copyWith(color: enabled ? null : colors.fgSubtle),
                        ),
                      ],
                    ),
                  ),
                  if (enabled)
                    Container(
                      width: AppSpace.s24,
                      height: AppSpace.s24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? colors.fgBrand : null,
                        border: selected ? null : Border.all(color: colors.strokeWeak, width: 2),
                        borderRadius: BorderRadius.circular(AppRadius.r3),
                      ),
                      child: selected
                          ? const LineIcon('M5 12.5l4.5 4.5L19 7.5', size: AppSpace.s16, color: AppColors.onSolid)
                          : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
