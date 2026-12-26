import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/image_viewer.dart' show saveFile;
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// "합격 1명, 불합격 2명".
String _countText(int accepted, int rejected) =>
    [if (accepted > 0) '합격 $accepted명', if (rejected > 0) '불합격 $rejected명'].join(', ');

/// 모집 글 하나에 온 지원서.
class RecruitApplicationsPage extends ConsumerStatefulWidget {
  const RecruitApplicationsPage({super.key, required this.id, required this.postId});

  final String id;
  final String postId;

  @override
  ConsumerState<RecruitApplicationsPage> createState() => _RecruitApplicationsPageState();
}

class _RecruitApplicationsPageState extends ConsumerState<RecruitApplicationsPage> with OneRequest {
  late final _provider = recruitApplicationsProvider((clubId: widget.id, id: widget.postId));

  Future<void> _sendResults(RecruitApplications found) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${_countText(found.readyAccepted, found.readyRejected)}에게 결과를 보낼까요?',
      message: [
        '보낸 뒤에는 바꿀 수 없어요.',
        if (found.readyAccepted > 0) '합격한 학생은 바로 부원이 돼요.',
        if (found.undecided > 0) '정하지 않은 ${found.undecided}명에게는 보내지 않아요.',
      ].join(' '),
      confirmLabel: '보내기',
    );
    if (!confirmed) return;
    ({int accepted, int rejected})? sent;
    await send(() async => sent = await ref.read(clubOfficeRepositoryProvider).sendResults(widget.id, widget.postId));
    if (!mounted) return;
    if (sent case (:final accepted, :final rejected)) {
      final count = _countText(accepted, rejected);
      showNotice(context, count.isEmpty ? '이미 모두 보냈어요' : '$count에게 결과를 보냈어요');
      ref.invalidate(_provider);
      refreshPeople(ref, widget.id);
    }
  }

  Future<void> _download() => send(() async {
    final bytes = await ref.read(clubOfficeRepositoryProvider).downloadApplications(widget.id, widget.postId);
    if (mounted) await saveFile(context, (name: '동아리 지원서.csv', contentType: 'text/csv', bytes: bytes));
  });

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '지원서', what: '지원서를', provider: _provider, builder: _content);

  List<Widget> _content(RecruitApplications found, MyClubs mine) {
    final ready = found.readyAccepted + found.readyRejected;
    final base = '/clubs/${widget.id}/manage';
    return [
      Semantics(header: true, child: Text(keepWords(found.title), style: Theme.of(context).textTheme.headlineMedium)),
      ClubNote(recruitPeriod(found.startsOn, found.endsOn)),
      ClubNote(
        [
          '지원서 ${found.total}개',
          if (found.undecided > 0) '정하기 전 ${found.undecided}개',
          if (ready > 0) '보내기 전 $ready개',
          if (found.sent > 0) '결과를 보낸 지원서 ${found.sent}개',
        ].join(' · '),
      ),
      if (ready > 0)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s8),
          child: AppButton(label: '결과 보내기', onPressed: isBusy ? null : () => _sendResults(found)),
        ),
      ClubButtons([
        if (found.total > 0) ('파일로 내려받기', isBusy ? null : _download),
        ('모집 글 고치기', () => context.push('$base/posts/${widget.postId}')),
      ]),
      if (found.applications.isEmpty) const ClubNote('지원서가 오면 여기에 보여요.'),
      for (final it in found.applications)
        ClubTapRow(
          title: it.name,
          about: [
            [it.studentId, ?it.major, ?gradeText(it.grade)].join(' · '),
            '${whenText(it.submittedAt)}에 지원했어요',
            if (it.memo.isNotEmpty) it.memo,
          ].join('\n'),
          state: switch (it.decision) {
            null => '정하기 전이에요',
            final decision => '${decision.label} · ${it.resultSentAt == null ? '보내기 전이에요' : '결과를 보냈어요'}',
          },
          isTodo: it.decision == null,
          lead: AvatarImage(it.avatar, size: 40),
          onTap: () => context.push('$base/recruits/${widget.postId}/${it.id}'),
        ),
    ];
  }
}
