import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/auth_providers.dart';
import '../../../auth/domain/entities/profile.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/profile_form.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_detail.dart';
import '../../../notice/presentation/verdict_line.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_board.dart';
import '../providers/knowledge_provider.dart';
import 'failed_notices.dart';

/// 바텀시트의 내용: 요약, 고른 묶음, 고른 공지, 점수 넣기. web/components/knowledge/KnowledgePanel.tsx와 같다.
class KnowledgeSheet extends ConsumerStatefulWidget {
  const KnowledgeSheet({super.key, required this.lens, required this.initial, required this.onPick});

  final Lens lens;

  /// 처음에 보일 묶음이나 공지. null이면 요약이다.
  final String? initial;

  /// 시트 안에서 고른 것을 그래프에도 알린다.
  final ValueChanged<String?> onPick;

  @override
  ConsumerState<KnowledgeSheet> createState() => _KnowledgeSheetState();
}

class _KnowledgeSheetState extends ConsumerState<KnowledgeSheet> {
  late String? _selected = widget.initial;

  /// 방금 한 일의 결과. 알림은 시트에 가려서 시트 안에 적는다.
  String? _note;
  bool _busy = false;

  void _pick(String? id) {
    setState(() {
      _selected = id;
      _note = null;
    });
    widget.onPick(id);
  }

  Future<void> _toggleSave(KnowledgeNotice notice, bool saved) async {
    setState(() => _note = null);
    try {
      await ref.read(savesProvider.notifier).setSaved(notice.notice, saved: !saved);
    } catch (error) {
      if (mounted) setState(() => _note = errorMessageOf(error));
    }
  }

  Future<void> _saveProfile(ProfileField field, ProfileEntry entry, KnowledgeBoard board, int count) async {
    setState(() {
      _busy = true;
      _note = null;
    });
    // 저장하는 동안 시트를 닫아도 그래프와 내 정보는 새 값을 따라야 한다
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(authRepositoryProvider).saveProfile(field, entry);
      container.invalidate(meProvider);
      // 새 값으로 다시 판정한 뒤에 바꿔 넣어, 그래프가 비었다가 다시 그려지지 않게 한다
      await Future.wait([
        for (final notice in board.knowledge.notices)
          container
              .refresh(knowledgeDetailProvider(notice.id).future)
              // 하나가 실패해도 나머지는 바꾼다. 실패한 공지는 상세에서 다시 시도한다
              .then<void>((_) {}, onError: (Object _) {}),
      ]);
      if (!mounted) return;
      _pick(null);
      setState(() => _note = '저장했어요. $count건을 다시 확인했어요.');
    } catch (error) {
      if (mounted) setState(() => _note = errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ref
        .watch(knowledgeProvider)
        .when(
          skipError: true,
          data: _sheet,
          error: (_, _) => const SizedBox.shrink(),
          loading: () => const SizedBox.shrink(),
        );
  }

  Widget _sheet(Knowledge knowledge) {
    final leaf = knowledge.notices.where((n) => n.id == _selected).firstOrNull;
    final board = KnowledgeBoard.watch(
      ref,
      knowledge: knowledge,
      lens: widget.lens,
      needDetails: widget.lens.needsDetail || leaf != null,
    );
    final hub = board.hubs.where((h) => h.id == _selected).firstOrNull;
    if (leaf != null) return _notice(board, leaf);
    if (hub?.need case final need?) return _needForm(board, hub!, need);
    return _frame([
      if (hub != null)
        ..._hubView(board, hub)
      else if (board.waiting) ...[
        _title('내 브레인'),
        _muted('찾고 있어요'),
      ] else
        ..._summary(board),
    ]);
  }

  // 내용만 굴리고 행동 버튼은 아래에 붙여 둔다
  Widget _frame(List<Widget> children, {List<Widget> actions = const []}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.62),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
              children: children,
            ),
          ),
          if (_note case final note?)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  note,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand),
                ),
              ),
            ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s12),
              child: Column(spacing: AppSpace.s8, children: actions),
            ),
        ],
      ),
    );
  }

  Widget _title(String text) =>
      Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge));

  Widget _muted(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s8),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
  );

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s20, bottom: AppSpace.s4),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.extraBold)),
  );

  Widget get _back => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      onPressed: () => _pick(null),
      style: TextButton.styleFrom(foregroundColor: context.colors.fgMuted, padding: EdgeInsets.zero),
      child: const Text('‹ 모두 보기'),
    ),
  );

  /// 마감이 가까운 것부터. 마감일을 모르면 뒤에 둔다.
  List<Widget> _rows(KnowledgeBoard board, Iterable<KnowledgeNotice> notices) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final sorted = notices.toList()
      ..sort((a, b) {
        final left = a.applyEnd, right = b.applyEnd;
        if (left == null || right == null) return left == right ? 0 : (left == null ? 1 : -1);
        return left.compareTo(right);
      });
    return [
      for (final notice in sorted)
        InkWell(
          onTap: () => _pick(notice.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s12,
              children: [
                SizedBox(
                  // 마감 글자(14)가 커지는 만큼 칸도 넓힌다
                  width: MediaQuery.textScalerOf(context).scale(14) * 5.4,
                  child: Text(
                    board.due(notice),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: AppFont.bold,
                      color: notice.applyEnd == null || board.closed(notice) ? colors.fgSubtle : colors.fgBrand,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords(notice.title), style: textTheme.bodyLarge),
                      Text(board.saved(notice) ? '저장한 공지' : '열어 본 공지', style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  Iterable<KnowledgeNotice> _of(KnowledgeBoard board, Hub hub) =>
      board.knowledge.notices.where((n) => hub.ids.contains(n.id));

  List<Widget> _summary(KnowledgeBoard board) {
    final colors = context.colors;
    final notices = board.knowledge.notices;
    final fresh = notices.where(board.knowledge.isFresh).length;
    final soon = notices.where((n) {
      final end = n.applyEnd;
      if (end == null) return false;
      final left = daysLeft(end, board.today);
      return left >= 0 && left <= 7;
    }).toList();
    Widget key(String text, {required Color fill, required Color line, double halo = 0}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: line, width: 2),
            boxShadow: [if (halo > 0) BoxShadow(color: colors.fgBrand.withValues(alpha: 0.3), spreadRadius: halo)],
          ),
        ),
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
    return [
      _title('내 브레인'),
      _muted('공지 ${notices.length}건이 붙었어요.${fresh > 0 ? ' $fresh건은 지난 방문 뒤 새로 붙었어요.' : ''}'),
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s12),
        child: widget.lens.needsDetail && board.errors.isNotEmpty
            ? FailedNotices(board)
            : Text(headline(widget.lens, board.hubs, notices.length), style: Theme.of(context).textTheme.titleLarge),
      ),
      Wrap(
        spacing: AppSpace.s14,
        runSpacing: AppSpace.s4,
        children: [
          key('저장한 공지', fill: colors.fgBrand, line: colors.fgBrand),
          key('열어 본 공지', fill: Colors.transparent, line: colors.fgSubtle),
          key('새로 붙음', fill: Colors.transparent, line: colors.fgBrand, halo: 3),
        ],
      ),
      if (widget.lens != Lens.interest)
        for (final hub in board.hubs) ...[_section('${hub.label} ${hub.ids.length}'), ..._rows(board, _of(board, hub))]
      else if (soon.isNotEmpty) ...[_section('곧 마감해요'), ..._rows(board, soon)],
    ];
  }

  List<Widget> _hubView(KnowledgeBoard board, Hub hub) => [
    _back,
    _title(hub.label),
    _muted(hub.id.startsWith('doc-') && hub.on ? '이 서류를 ${hub.ids.length}건에 낼 수 있어요.' : '${hub.ids.length}건을 모았어요.'),
    const SizedBox(height: AppSpace.s8),
    ..._rows(board, _of(board, hub)),
  ];

  Widget _needForm(KnowledgeBoard board, Hub hub, ProfileField need) {
    return ProfileForm(
      key: ValueKey(need),
      field: need,
      onSave: (entry) => _saveProfile(need, entry, board, hub.ids.length),
      builder: (context, fields, ready, submit) => _frame(
        [
          _back,
          _title(need == ProfileField.gpa ? '평점을 알려 주세요' : '어학 점수를 알려 주세요'),
          _muted('이 점수가 필요한 공지 ${hub.ids.length}건을 바로 확인해 드려요.'),
          const SizedBox(height: AppSpace.s16),
          fields,
          _section('기다리는 공지'),
          ..._rows(board, _of(board, hub)),
        ],
        actions: [AppButton(label: '저장하기', onPressed: _busy ? null : submit)],
      ),
    );
  }

  Widget _notice(KnowledgeBoard board, KnowledgeNotice notice) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final detail = board.details[notice.id];
    final error = board.errors[notice.id];
    final closed = board.closed(notice);
    final saved = board.saved(notice);
    final docs = reusableOf(detail?.submissions ?? const []);
    final same = board.knowledge.notices
        .where(
          (other) =>
              other.id != notice.id &&
              !board.closed(other) &&
              reusableOf(board.details[other.id]?.submissions ?? const []).any(docs.contains),
        )
        .toList();

    Widget line(String mark, Color color, String text, [String? note]) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s10,
        children: [
          LineIcon(mark, size: 20, color: color),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: textTheme.bodyLarge),
                if (note != null) Text(note, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );

    Widget condition(Condition c, String? program) {
      final result = closed ? ConditionResult.unknown : c.result ?? ConditionResult.unknown;
      return line(
        switch (result) {
          ConditionResult.match => checkIcon,
          ConditionResult.mismatch => noIcon,
          ConditionResult.unknown => unknownIcon,
        },
        result == ConditionResult.match ? colors.fgBrand : colors.fgSubtle,
        c.text,
        program == null ? result.label : '$program · ${result.label}',
      );
    }

    return _frame(
      [
        _back,
        _title(notice.title),
        _muted(
          '${notice.category.label} · '
          '${closed && notice.notice.status == NoticeStatus.current ? '마감됐어요' : board.due(notice)}',
        ),
        if (detail == null && error == null) _muted('찾고 있어요'),
        if (detail == null && error != null) ...[
          _muted(errorMessageOf(error)),
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '다시 시도하기', onPressed: () => ref.invalidate(knowledgeDetailProvider(notice.id))),
          ),
        ],
        if (detail != null) ...[
          _section('지원 조건'),
          if (detail.eligibility.every((group) => group.conditions.isEmpty))
            _muted(detail.analyzed ? '원문에 지원 조건이 따로 적혀 있지 않아요' : '지원 조건을 아직 확인하지 못했어요'),
          for (final group in detail.eligibility)
            for (final c in group.conditions) condition(c, group.program),
          if (detail.submissions.isNotEmpty) ...[
            _section('낼 서류'),
            for (final doc in detail.submissions)
              line('M7 3h7l4 4v14H7zM14 3v4h4M10 12h5M10 16h5', colors.fgSubtle, doc),
          ],
          if (same.isNotEmpty) ...[_section('같은 서류를 내는 공지'), ..._rows(board, same)],
        ],
      ],
      actions: [
        AppButton(label: '공지 자세히 보기', onPressed: () => context.push('/notices/${notice.id}')),
        AppButton(label: saved ? '저장했어요' : '저장하기', neutral: true, onPressed: () => _toggleSave(notice, saved)),
      ],
    );
  }
}
