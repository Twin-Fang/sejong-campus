import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/repositories/club_activity_repository.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// 투표 하나. 고르고 바꾸고 취소하며, 답하면 지금까지의 결과를 본다.
class ClubPollPage extends ConsumerStatefulWidget {
  const ClubPollPage({super.key, required this.id, required this.pollId});

  final String id;
  final String pollId;

  @override
  ConsumerState<ClubPollPage> createState() => _ClubPollPageState();
}

class _ClubPollPageState extends ConsumerState<ClubPollPage> with OneRequest {
  late final _provider = clubPollProvider((clubId: widget.id, id: widget.pollId));

  /// 고르는 중인 보기. 다시 고르는 중이 아니고 이미 답했으면 쓰지 않는다.
  Set<String> _picked = const {};
  bool _again = false;

  ClubActivityRepository get _repository => ref.read(clubActivityRepositoryProvider);

  Future<void> _act(Future<void> Function() action, String done) async {
    if (!await send(action) || !mounted) return;
    setState(() {
      _again = false;
      _picked = const {};
    });
    showNotice(context, done);
    refreshActivity(ref);
    ref.invalidate(_provider);
  }

  Future<void> _remind() async {
    int? reminded;
    await send(() async => reminded = await _repository.remind(widget.id, ClubActivity.polls, widget.pollId));
    if (reminded == null || !mounted) return;
    showNotice(context, '$reminded명에게 다시 알렸어요');
    ref.invalidate(_provider);
  }

  Future<void> _close() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '투표를 마감할까요?',
      message: '더 고르거나 바꿀 수 없고 부원 모두 결과를 볼 수 있어요.',
      confirmLabel: '마감하기',
    );
    if (confirmed) await _act(() => _repository.closePoll(widget.id, widget.pollId), '투표를 마감했어요');
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '이 투표를 지울까요?',
      message: '고른 답도 함께 지우고 되돌릴 수 없어요.',
      confirmLabel: '지우기',
    );
    if (!confirmed) return;
    if (!await send(() => _repository.delete(widget.id, ClubActivity.polls, widget.pollId)) || !mounted) return;
    showNotice(context, '투표를 지웠어요');
    refreshActivity(ref);
    leaveTo(context, '/clubs/${widget.id}/polls');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '투표', what: '투표를', provider: _provider, builder: _content);

  List<Widget> _content(ClubPoll poll, MyClubs mine) {
    final waiting = poll.total - poll.answered;
    return [
      Semantics(header: true, child: Text(keepWords(poll.question), style: Theme.of(context).textTheme.headlineMedium)),
      ClubNote('${pollEndText(poll)} · ${poll.total}명 중 ${poll.answered}명이 답했어요'),
      if (poll.anonymous) const ClubNote('익명 투표예요. 누가 골랐는지는 운영진도 볼 수 없어요.'),
      if (!poll.closed && (_again || !poll.isAnswered)) ..._vote(poll),
      if (poll.resultVisible) ..._result(poll) else const ClubNote('답하면 지금까지의 결과를 볼 수 있어요.'),
      if (poll.isAnswered && !poll.closed && !_again)
        ClubButtons([
          (
            '다시 고르기',
            // 전에 고른 것에서 시작한다
            () => setState(() {
              _again = true;
              _picked = {
                for (final option in poll.options)
                  if (option.mine) option.id,
              };
            }),
          ),
          (
            '고른 것 취소하기',
            isBusy ? null : () => _act(() => _repository.answerPoll(widget.id, widget.pollId, const []), '고른 것을 취소했어요'),
          ),
        ]),
      if (mine.gradeIn(widget.id) != null) ...[
        const ClubHeading('투표 관리'),
        ClubNames(
          title: '답하지 않은 사람',
          people: [for (final person in poll.unanswered ?? const <ClubName>[]) (person: person, about: '')],
        ),
        ClubButtons([
          if (!poll.closed) ...[
            if (waiting > 0) remindButton(waiting, poll.remindedOn, isBusy ? null : _remind),
            ('고치기', () => context.push('/clubs/${widget.id}/polls/${widget.pollId}/edit')),
            ('지금 마감하기', isBusy ? null : _close),
          ],
          ('지우기', isBusy ? null : _delete),
        ]),
      ],
    ];
  }

  List<Widget> _vote(ClubPoll poll) => [
    ClubHeading(poll.multiple ? '여러 개 고를 수 있어요' : '하나를 골라 주세요'),
    for (final option in poll.options)
      ClubChoice(
        label: option.content,
        many: poll.multiple,
        selected: _picked.contains(option.id),
        onTap: () => setState(
          () => _picked = !poll.multiple
              ? {option.id}
              : _picked.contains(option.id)
              ? {..._picked.where((id) => id != option.id)}
              : {..._picked, option.id},
        ),
      ),
    const SizedBox(height: AppSpace.s12),
    AppButton(
      label: '투표하기',
      onPressed: isBusy || _picked.isEmpty
          ? null
          : () => _act(() => _repository.answerPoll(widget.id, widget.pollId, [..._picked]), '투표했어요'),
    ),
    if (_again) AppLinkButton(label: '바꾸지 않고 닫기', onPressed: () => setState(() => _again = false)),
  ];

  /// 보기마다 고른 수와 막대. 막대의 길이는 답한 사람 가운데의 비율이고, 내가 고른 것은 대표색이다.
  List<Widget> _result(ClubPoll poll) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return [
      ClubHeading(poll.closed ? '결과' : '지금까지 결과'),
      for (final option in poll.options) ...[
        const SizedBox(height: AppSpace.s10),
        MergeSemantics(
          child: Row(
            spacing: AppSpace.s12,
            children: [
              Expanded(
                child: Text(
                  keepWords('${option.content}${option.mine ? ' · 내가 골랐어요' : ''}'),
                  style: textTheme.bodyLarge,
                ),
              ),
              Text('${option.count ?? 0}명', style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        // 수는 위에 글로 있어 화면 낭독기가 막대를 또 읽지 않게 한다
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r1),
            child: LinearProgressIndicator(
              value: poll.answered == 0 ? 0 : (option.count ?? 0) / poll.answered,
              minHeight: AppSpace.s8,
              color: option.mine ? colors.fgBrand : colors.fgSubtle,
              backgroundColor: colors.bgNeutralWeak,
            ),
          ),
        ),
        ClubNames(
          title: '고른 사람',
          people: [for (final person in option.voters ?? const <ClubName>[]) (person: person, about: '')],
        ),
      ],
    ];
  }
}
