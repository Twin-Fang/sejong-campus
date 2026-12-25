import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../domain/entities/exam.dart';
import '../providers/exam_data_providers.dart';
import '../widgets/exam_tile.dart';

const _typing = Duration(milliseconds: 300);

/// 족보. 과목이나 교수로 찾고, 산 자료와 올린 자료를 따로 본다.
class ExamListPage extends ConsumerStatefulWidget {
  const ExamListPage({super.key, this.query = ''});

  /// 처음에 찾아 둘 말.
  final String query;

  @override
  ConsumerState<ExamListPage> createState() => _ExamListPageState();
}

class _ExamListPageState extends ConsumerState<ExamListPage> {
  late final _input = TextEditingController(text: widget.query);
  late ExamFilter _filter = (view: ExamView.onSale, query: widget.query, kind: null);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _search(String query) {
    _debounce?.cancel();
    _debounce = Timer(_typing, () {
      setState(() => _filter = (view: _filter.view, query: query.trim(), kind: _filter.kind));
    });
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(examListProvider(_filter));
      await ref.read(examListProvider(_filter).future);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _more() async {
    try {
      await ref.read(examListProvider(_filter).notifier).more();
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  String _noteOf(Exam exam) {
    if (exam.hidden) return '확인하고 있어요';
    if (_filter.view == ExamView.mine && !exam.onSale) return '판매를 멈췄어요';
    return '${exam.salesCount}명이 샀어요 · 좋아요 ${exam.likeCount} · 싫어요 ${exam.dislikeCount}';
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(examListProvider(_filter));
    final textTheme = Theme.of(context).textTheme;
    final list = async.isReloading ? null : async.value;
    return BackScaffold(
      title: '족보',
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.s12,
                      children: [
                        Text('시험 자료를 크레딧으로 사고팔아요. 한 번 사면 계속 받을 수 있어요.', style: textTheme.bodyMedium),
                        Wrap(
                          spacing: AppSpace.s8,
                          runSpacing: AppSpace.s8,
                          children: [
                            for (final view in ExamView.values)
                              AppChip(
                                label: view.label,
                                selected: _filter.view == view,
                                onTap: () =>
                                    setState(() => _filter = (view: view, query: _filter.query, kind: _filter.kind)),
                              ),
                          ],
                        ),
                        AppTextField(
                          hint: '과목이나 교수 이름',
                          controller: _input,
                          textInputAction: TextInputAction.search,
                          onChanged: _search,
                        ),
                        Wrap(
                          spacing: AppSpace.s8,
                          runSpacing: AppSpace.s8,
                          children: [
                            for (final kind in ExamKind.values)
                              AppChip(
                                label: kind.label,
                                selected: _filter.kind == kind,
                                onTap: () => setState(
                                  () => _filter = (
                                    view: _filter.view,
                                    query: _filter.query,
                                    kind: _filter.kind == kind ? null : kind,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (list != null)
                          Text(
                            list.total > 0
                                ? '자료 ${list.total}개'
                                : _filter.query.isNotEmpty || _filter.kind != null
                                ? '맞는 자료를 찾지 못했어요. 다른 말로 찾아보세요.'
                                : _filter.view.empty,
                            style: textTheme.bodyMedium,
                          ),
                      ],
                    ),
                  ),
                  if (list != null) ...[
                    for (final exam in list.rows)
                      ExamTile(exam: exam, note: _noteOf(exam), onTap: () => context.push('/exams/${exam.id}')),
                    if (list.next < list.pages)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                        child: AppLinkButton(label: '더 보기', onPressed: _more),
                      ),
                  ] else if (async.hasError && !async.isLoading)
                    Padding(
                      padding: const EdgeInsets.all(AppSpace.s20),
                      child: SectionFailed(
                        '자료를 불러오지 못했어요. ${errorMessageOf(async.error!)}',
                        onRetry: () => ref.invalidate(examListProvider(_filter)),
                      ),
                    )
                  else
                    const SizedBox(
                      height: 320,
                      child: SkeletonList(row: SkeletonRow(lines: [.6, .5, .7], trailing: 48)),
                    ),
                  Center(
                    child: AppLinkButton(label: '저작권 삭제 요청', arrow: true, onPressed: () => context.push('/takedown')),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppButton(label: '자료 올리기', onPressed: () => context.push('/exams/upload')),
          ),
        ],
      ),
    );
  }
}
