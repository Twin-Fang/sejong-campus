import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../campus_guide/presentation/providers/campus_guide_data_providers.dart';
import '../../../classroom/presentation/widgets/slot_picker.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../community/presentation/widgets/similar_posts.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/lab_post.dart';
import '../lab_post_labels.dart';
import '../providers/lab_post_data_providers.dart';
import '../widgets/lab_post_row.dart';

const _path = '/graduate/recruits';

/// 연구실 모집. [labId]를 주면 그 연구실의 글만 보인 채로 시작한다.
class LabPostsPage extends StatelessWidget {
  const LabPostsPage({super.key, this.labId});

  final String? labId;

  // 연구실 글은 커뮤니티 글이라 커뮤니티 이용에 동의해야 볼 수 있다
  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '연구실 모집',
    body: CommunityGate(
      failed: '연구실 모집을 불러오지 못했어요',
      builder: (_) => _Posts(labId: labId),
    ),
  );
}

class _Posts extends ConsumerStatefulWidget {
  const _Posts({required this.labId});

  final String? labId;

  @override
  ConsumerState<_Posts> createState() => _PostsState();
}

class _PostsState extends ConsumerState<_Posts> {
  final _input = TextEditingController();
  String _query = '';
  String _department = '';
  LabTarget? _target;
  LabPostType? _type;
  late String? _labId = widget.labId;
  bool _openOnly = false;

  LabPostFilter get _filter =>
      (query: _query, department: _department, target: _target, type: _type, professorId: _labId, openOnly: _openOnly);

  bool get _isFiltered =>
      _query.isNotEmpty || _department.isNotEmpty || _target != null || _type != null || _labId != null || _openOnly;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(similarLabPostsProvider);
    final list = labPostListProvider(_filter);
    // 받지 못했던 목록은 처음부터 받고, 실패는 화면이 알린다
    if (ref.read(list).value == null) {
      ref.invalidate(list);
    } else {
      await attempt(context, ref.read(list.notifier).refresh);
    }
  }

  @override
  Widget build(BuildContext context) => RefetchOnReturn(
    path: _path,
    onReturn: _refresh,
    child: WriteScaffold(
      label: '글쓰기',
      onWrite: () => context.push(Uri(path: '$_path/write', queryParameters: {'lab': ?_labId}).toString()),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(child: _filters()),
            _results(),
            // 글쓰기 버튼이 마지막 글을 가리지 않게 비운다
            const SliverToBoxAdapter(child: SizedBox(height: writeButtonSpace)),
          ],
        ),
      ),
    ),
  );

  Widget _filters() {
    // 학과와 연구실 이름은 곁들이는 것이라 받지 못해도 목록은 본다
    final professors = ref.watch(professorsProvider).value ?? const [];
    final departments = {for (final one in professors) ...one.departments}.toList()..sort();
    final lab = professors.where((one) => one.id == _labId).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          const MutedText('연구생을 찾는 연구실과 연구실 소식을 모아 봐요.'),
          AppTextField(
            hint: '연구분야나 교수 이름으로 찾아보세요',
            controller: _input,
            maxLength: 100,
            textInputAction: TextInputAction.search,
            onSubmitted: (text) => setState(() => _query = text.trim()),
          ),
          // 학과가 많아 목록이 스크롤되는데, 기본 펼침 목록은 스크롤바를 늘 보인다
          ScrollbarTheme(
            data: const ScrollbarThemeData(thickness: WidgetStatePropertyAll(0)),
            child: SelectField(
              label: '학과',
              value: _department,
              items: {'': '모든 학과', for (final name in departments) name: name},
              onChanged: (name) => setState(() => _department = name),
            ),
          ),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              AppChip(label: '모집 중만', selected: _openOnly, onTap: () => setState(() => _openOnly = !_openOnly)),
              for (final type in LabPostType.values)
                AppChip(
                  label: '${type.label} 글',
                  selected: _type == type,
                  onTap: () => setState(() => _type = _type == type ? null : type),
                ),
              for (final target in LabTarget.values)
                AppChip(
                  label: target.label,
                  selected: _target == target,
                  onTap: () => setState(() => _target = _target == target ? null : target),
                ),
            ],
          ),
          if (_labId != null)
            Align(
              alignment: Alignment.centerLeft,
              child: AppChip(
                label: '${lab == null ? '고른 연구실' : '${lab.name} 교수 연구실'} 글만 보고 있어요 · 모두 보기',
                selected: true,
                onTap: () => setState(() => _labId = null),
              ),
            ),
        ],
      ),
    );
  }

  Widget _results() {
    final provider = labPostListProvider(_filter);
    final async = ref.watch(provider);
    final found = async.value;
    final similar = _query.isEmpty ? null : ref.watch(similarLabPostsProvider(_filter));
    final close = similar?.found ?? const <LabPost>[];
    if (found == null || (found.items.isEmpty && (similar?.waiting ?? false))) {
      return SliverPadding(
        padding: const EdgeInsets.all(AppSpace.s20),
        sliver: SliverList.list(
          children: found == null && async.hasError && !async.isLoading
              ? [SectionFailed('글을 불러오지 못했어요. ${errorMessageOf(async.error!)}', onRetry: _refresh)]
              : const [
                  SkeletonRow(lines: [.2, .7, .5, .4]),
                  SkeletonRow(lines: [.2, .7, .5, .4]),
                  SkeletonRow(lines: [.2, .7, .5, .4]),
                ],
        ),
      );
    }
    if (found.items.isEmpty && close.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s40),
          child: MutedText(_isFiltered ? '맞는 글을 찾지 못했어요. 고른 조건을 바꿔 보세요.' : '첫 모집 글을 올려 보세요.'),
        ),
      );
    }
    const divider = Divider(indent: AppSpace.s20, endIndent: AppSpace.s20);
    return SliverMainAxisGroup(
      slivers: [
        SliverList.separated(
          itemCount: found.items.length + (found.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => divider,
          itemBuilder: (_, index) => index == found.items.length
              ? LoadMoreButton(label: '글 더 보기', onLoad: ref.read(provider.notifier).loadMore)
              : LabPostRow(found.items[index]),
        ),
        if (close.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            sliver: SliverToBoxAdapter(
              child: SimilarTitle(count: close.length, alone: found.items.isEmpty),
            ),
          ),
          SliverList.separated(
            itemCount: close.length,
            separatorBuilder: (_, _) => divider,
            itemBuilder: (_, index) => LabPostRow(close[index]),
          ),
        ],
      ],
    );
  }
}
