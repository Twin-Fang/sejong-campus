import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// 부원에게만 보이는 공지. 운영진은 누가 읽었는지 보고 다시 알린다.
class ClubNoticePage extends ConsumerStatefulWidget {
  const ClubNoticePage({super.key, required this.id, required this.noticeId});

  final String id;
  final String noticeId;

  @override
  ConsumerState<ClubNoticePage> createState() => _ClubNoticePageState();
}

class _ClubNoticePageState extends ConsumerState<ClubNoticePage> with OneRequest {
  late final _provider = clubNoticeProvider((clubId: widget.id, id: widget.noticeId));

  Future<void> _remind() async {
    int? reminded;
    await send(() async {
      reminded = await ref
          .read(clubActivityRepositoryProvider)
          .remind(widget.id, ClubActivity.notices, widget.noticeId);
    });
    if (reminded == null || !mounted) return;
    showNotice(context, '$reminded명에게 다시 알렸어요');
    ref.invalidate(_provider);
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '이 공지를 지울까요?',
      message: '지우면 되돌릴 수 없어요.',
      confirmLabel: '지우기',
    );
    if (!confirmed) return;
    final repository = ref.read(clubActivityRepositoryProvider);
    if (!await send(() => repository.delete(widget.id, ClubActivity.notices, widget.noticeId)) || !mounted) return;
    showNotice(context, '공지를 지웠어요');
    refreshActivity(ref);
    leaveTo(context, '/clubs/${widget.id}/notices');
  }

  @override
  Widget build(BuildContext context) {
    // 열면 읽은 것이 되니 목록의 "새 공지"를 다시 받는다
    ref.listen(_provider, (before, now) {
      if (now.hasValue && !(before?.hasValue ?? false)) refreshActivity(ref);
    });
    return ClubMemberView(title: '공지', what: '공지를', provider: _provider, builder: _content);
  }

  List<Widget> _content(ClubNotice notice, MyClubs mine) {
    final textTheme = Theme.of(context).textTheme;
    final counts = notice.counts, unread = notice.unread;
    return [
      Semantics(header: true, child: Text(keepWords(notice.title), style: textTheme.headlineMedium)),
      ClubNote([?notice.author, whenText(notice.createdAt), if (notice.edited) '고친 공지예요'].join(' · ')),
      const SizedBox(height: AppSpace.s12),
      Text(keepWords(notice.content), style: textTheme.bodyLarge),
      if (counts != null && unread != null && mine.gradeIn(widget.id) != null) ...[
        ClubHeading('${counts.total}명 중 ${counts.read}명이 읽었어요'),
        ClubNames(title: '아직 읽지 않은 사람', people: [for (final person in unread) (person: person, about: '')]),
        ClubButtons([
          if (unread.isNotEmpty) remindButton(unread.length, notice.remindedOn, isBusy ? null : _remind),
          ('고치기', () => context.push('/clubs/${widget.id}/notices/${widget.noticeId}/edit')),
          ('지우기', isBusy ? null : _delete),
        ]),
      ],
    ];
  }
}
