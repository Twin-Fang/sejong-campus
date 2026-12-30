import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../friend/presentation/friend_labels.dart' show searchPath;
import '../../../market/presentation/widgets/form_fields.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/admin_member.dart';
import '../../domain/entities/admin_permission.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_paged.dart';
import '../widgets/admin_parts.dart';

const _maxReason = 200;
const _dayOptions = [(1, '1일'), (7, '7일'), (30, '30일'), (null, '영구')];

/// 정지 기간과 가입일은 해를 넘길 수 있어 연도까지 보인다.
String _fullTime(DateTime at) => '${pastDateLabel(seoulTime(at))} ${clockText(at)}';

/// 회원 수와 학생 목록. 학번, 이름, 학과로 찾는다.
class AdminMembersPage extends ConsumerStatefulWidget {
  const AdminMembersPage({super.key});

  @override
  ConsumerState<AdminMembersPage> createState() => _AdminMembersPageState();
}

class _AdminMembersPageState extends ConsumerState<AdminMembersPage> {
  final _text = TextEditingController();
  String _query = '';
  MemberFilter _filter = MemberFilter.all;
  int _pages = 1;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _search(String text) => setState(() {
    _query = text.trim();
    _pages = 1;
  });

  @override
  Widget build(BuildContext context) {
    final keys = [for (var page = 0; page < _pages; page++) (query: _query, filter: _filter, page: page)];
    final pages = [for (final key in keys) ref.watch(adminMembersProvider(key))];
    final found = pages.first.value?.total ?? 0;
    return AdminScaffold(
      title: '학생 관리',
      onRefresh: () async {
        refreshAdminMembers(ProviderScope.containerOf(context));
        await ref.read(adminMembersProvider(keys.first).future).then((_) {}, onError: (_) {});
      },
      children: [
        _counts(),
        const SizedBox(height: AppSpace.s8),
        const SectionGap(),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: AppTextField(
            hint: '학번, 이름, 학과로 검색해 보세요',
            controller: _text,
            textInputAction: TextInputAction.search,
            prefixIcon: const Center(widthFactor: 1, child: LineIcon(searchPath, size: 22)),
            // 다 지우면 바로 모든 학생을 보인다
            onChanged: (text) {
              if (text.isEmpty) _search(text);
            },
            onSubmitted: _search,
          ),
        ),
        AppLineTabs(
          options: [for (final filter in MemberFilter.values) (filter, filter.label)],
          selected: _filter,
          onSelect: (filter) {
            // 접속은 계속 바뀌어서 탭을 옮길 때 위의 수도 다시 받아 목록과 맞춘다
            ref.invalidate(adminMemberCountsProvider);
            setState(() {
              _filter = filter;
              _pages = 1;
            });
          },
        ),
        if (_query.isNotEmpty && found > 0) AdminNote('${commaText(found)}명을 찾았어요'),
        ...pagedRows(
          pages: pages,
          empty: _query.isNotEmpty ? '맞는 학생을 찾지 못했어요. 다른 낱말로 검색해 보세요.' : _filter.empty,
          row: (member) => AdminItem(
            title: member.name,
            about: [member.studentId, ?member.major].join(' · '),
            tail: switch (member.lastSeenAt) {
              final at? when _filter.seen != null => '${clockText(at)} 접속',
              _ when member.suspended.isNotEmpty => '${member.suspended.map((scope) => scope.label).join(', ')} 정지',
              _ => '${pastDateLabel(seoulTime(member.joinedAt))} 가입',
            },
            onTap: () => context.push('/admin/members/${member.id}'),
          ),
          onMore: () => setState(() => _pages++),
          onRetry: () => ref.invalidate(adminMembersProvider(keys.last)),
        ),
      ],
    );
  }

  Widget _counts() {
    final async = ref.watch(adminMemberCountsProvider);
    if (async.value case final counts?) {
      return AdminFacts([
        for (final (label, count) in [
          ('전체 회원', counts.total),
          ('접속 중', counts.online),
          ('오늘 접속', counts.visited),
          ('오늘 가입', counts.today),
          ('최근 7일 가입', counts.recent),
          ('정지 중', counts.suspended),
        ])
          (label: label, value: '${commaText(count)}명', note: ''),
      ]);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: async.hasError && !async.isLoading
          ? SectionFailed('회원 수를 불러오지 못했어요.', onRetry: () => ref.invalidate(adminMemberCountsProvider))
          : const Column(
              children: [
                SkeletonRow(lines: [.5]),
                SkeletonRow(lines: [.5]),
              ],
            ),
    );
  }
}

/// 학생 한 명의 학교 정보, 정지, 활동. 성적, 다른 학생과의 채팅, AI 질문과 탈퇴는 웹에만 있다.
class AdminMemberPage extends ConsumerStatefulWidget {
  const AdminMemberPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AdminMemberPage> createState() => _AdminMemberPageState();
}

class _AdminMemberPageState extends ConsumerState<AdminMemberPage> with AdminAction {
  int _pages = 1;

  Future<void> _lift(MemberDetail member, Suspension suspension) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${member.name} 님의 ${suspension.scope.label} 정지를 풀까요?',
      message: '바로 다시 쓸 수 있어요.',
      confirmLabel: '정지 풀기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final done = await run(() => ref.read(adminRepositoryProvider).liftSuspension(suspension.id));
    // 그사이 다른 사람이 풀었어도 지금 상태를 다시 받는다
    refreshAdminMembers(container);
    if (done && mounted) showNotice(context, '정지를 풀었어요');
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: '학생 관리',
    value: ref.watch(adminMemberProvider(widget.id)),
    onRetry: () => ref.invalidate(adminMemberProvider(widget.id)),
    skeleton: const SkeletonDetail(facts: 4),
    builder: _page,
  );

  Widget _page(MemberDetail member) {
    final me = ref.watch(adminMeProvider).value;
    bool can(AdminPermission permission) => me?.can(permission) ?? false;
    final active = member.suspensions.where((suspension) => suspension.isActive).toList();
    final past = member.suspensions.where((suspension) => !suspension.isActive).toList();
    return AdminScaffold(
      title: '학생 관리',
      onRefresh: () async {
        ref.invalidate(adminMemberActivitiesProvider);
        await ref.refresh(adminMemberProvider(widget.id).future).then((_) {}, onError: (_) {});
      },
      footer: [
        if (can(AdminPermission.support))
          AppButton(label: '메시지 보내기', onPressed: () => context.push('/admin/support/${widget.id}')),
        if (can(AdminPermission.memberSuspend))
          AppButton(
            label: '정지하기',
            neutral: true,
            onPressed: isBusy ? null : () => context.push('/admin/members/${widget.id}/suspend'),
          ),
      ],
      children: [
        if (member.photo case final photo?)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                AvatarImage((character: Avatar.gate, photo: photo), size: AppSize.avatarRow),
                if (can(AdminPermission.memberPhoto))
                  AppLinkButton(label: '사진 지우기', onPressed: isBusy ? null : () => _deletePhoto(member)),
              ],
            ),
          ),
        AdminQuote(member.name, isStrong: true),
        AdminFacts([
          for (final (label, value) in [
            ('학번', member.studentId),
            ('학과', member.major),
            ('학년', member.grade == null ? null : '${member.grade}학년'),
            ('학적', member.enrollmentStatus),
            ('가입', _fullTime(member.joinedAt)),
          ])
            (label: label, value: value ?? '–', note: ''),
        ]),
        const SizedBox(height: AppSpace.s8),
        const SectionGap(),
        const AdminHeading('정지'),
        if (active.isEmpty) AdminNote(past.isEmpty ? '정지한 적이 없어요' : '지금은 정지하지 않았어요'),
        for (final suspension in active)
          StatusBox(
            label: '${suspension.scope.label} 정지 중',
            title: suspension.reason,
            note: _period(suspension),
            isAlarm: true,
            action: can(AdminPermission.memberSuspend)
                ? AppButton(label: '정지 풀기', neutral: true, onPressed: isBusy ? null : () => _lift(member, suspension))
                : null,
          ),
        if (past.isNotEmpty) ...[
          const AdminHeading('지난 정지'),
          for (final suspension in past) ...[
            _Record(
              title: suspension.reason,
              lines: ['${suspension.scope.label} · ${_period(suspension)}', _ended(suspension)],
            ),
            const Divider(),
          ],
        ],
        if (can(AdminPermission.memberActivity)) ...[
          const SizedBox(height: AppSpace.s8),
          const SectionGap(),
          const AdminHeading('활동'),
          ...pagedRows(
            pages: [
              for (var page = 0; page < _pages; page++)
                ref.watch(adminMemberActivitiesProvider((id: widget.id, page: page))),
            ],
            empty: '글이나 댓글을 쓰면 여기에 보여요',
            row: (activity) => _Record(
              title: activity.title,
              body: activity.content,
              lines: [
                '${_fullTime(activity.at)} · ${activity.action}',
                ?activity.detail,
                if (activity.deletedAt case final at?) '학생이 ${_fullTime(at)}에 지웠어요',
              ],
            ),
            onMore: () => setState(() => _pages++),
            onRetry: () => ref.invalidate(adminMemberActivitiesProvider((id: widget.id, page: _pages - 1))),
          ),
        ],
        if (me?.isOwner ?? false) const AdminNote('성적, 다른 학생과의 채팅, AI 질문을 보거나 탈퇴시키는 일은 웹 관리자 페이지에서 할 수 있어요.'),
      ],
    );
  }

  Future<void> _deletePhoto(MemberDetail member) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${member.name} 님의 프로필 사진을 지울까요?',
      message: '지우면 학생이 고른 캐릭터가 보여요. 학생은 사진을 다시 올릴 수 있어요.',
      confirmLabel: '사진 지우기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final done = await run(() => ref.read(adminRepositoryProvider).deleteMemberPhoto(widget.id));
    refreshAdminMembers(container);
    if (done && mounted) showNotice(context, '사진을 지웠어요');
  }

  String _period(Suspension suspension) {
    final end = suspension.endsAt;
    return '${_fullTime(suspension.createdAt)}부터 ${end == null ? '영구' : '${_fullTime(end)}까지'} · ${suspension.by} 님이 정지했어요';
  }

  String _ended(Suspension suspension) {
    final at = suspension.liftedAt;
    return at == null ? '기간이 끝났어요' : '${_fullTime(at)}에 ${suspension.liftedBy} 님이 풀었어요';
  }
}

/// 지난 정지나 활동 하나. 누를 것이 없다.
class _Record extends StatelessWidget {
  const _Record({required this.title, required this.lines, this.body});

  final String title;
  final String? body;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            Text(title, style: textTheme.bodyLarge),
            if (body case final body?)
              Text(body, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral)),
            for (final line in lines) Text(line, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// 범위와 기간을 고르고 까닭을 적어 정지한다. 무엇이 막히는지 보이고 한 번 더 묻는다.
class AdminSuspendPage extends ConsumerStatefulWidget {
  const AdminSuspendPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AdminSuspendPage> createState() => _AdminSuspendPageState();
}

class _AdminSuspendPageState extends ConsumerState<AdminSuspendPage> with AdminAction {
  final _reason = TextEditingController();
  SuspensionScope _scope = SuspensionScope.community;
  int? _days = 7;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _suspend(MemberDetail member) async {
    final days = _days;
    final confirmed = await showConfirmDialog(
      context,
      title: '${member.name} 님을 ${days == null ? '기한 없이' : '$days일 동안'} 정지할까요?',
      message: '${_scope.label}: ${_scope.effect}',
      confirmLabel: '정지하기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final done = await run(
      () => ref.read(adminRepositoryProvider).suspendMember(widget.id, _scope, days, _reason.text.trim()),
    );
    if (!done) return;
    refreshAdminMembers(container);
    if (!mounted) return;
    showNotice(context, '정지했어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: '정지하기',
    value: ref.watch(adminMemberProvider(widget.id)),
    onRetry: () => ref.invalidate(adminMemberProvider(widget.id)),
    builder: (member) {
      final isAgain = member.suspensions.any((suspension) => suspension.isActive && suspension.scope == _scope);
      return AdminScaffold(
        title: '정지하기',
        footer: [
          EffectNote(_scope.effect, lead: '${_scope.label} 정지'),
          if (isAgain) const EffectNote('지금 걸린 정지를 풀고 새로 정지해요.'),
          AppButton(label: '정지하기', onPressed: isBusy || _reason.text.trim().isEmpty ? null : () => _suspend(member)),
        ],
        children: [
          AdminFacts([personFact('정지할 학생', (name: member.name, studentId: member.studentId, major: member.major))]),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s24,
              children: [
                ChipField(
                  label: '막을 범위',
                  options: [for (final scope in SuspensionScope.values) (scope, scope.label)],
                  selected: _scope,
                  onSelect: (scope) => setState(() => _scope = scope),
                ),
                ChipField<int?>(
                  label: '기간',
                  options: _dayOptions,
                  selected: _days,
                  onSelect: (days) => setState(() => _days = days),
                ),
                AppTextField(
                  label: '정지하는 까닭',
                  hint: '관리 기록에 남아요',
                  controller: _reason,
                  maxLength: _maxReason,
                  minLines: 2,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
