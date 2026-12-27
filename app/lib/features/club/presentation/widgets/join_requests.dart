import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import 'club_fields.dart';
import 'club_parts.dart';
import 'club_sheet.dart';

const _first = 5;

/// 기다리는 가입 신청으로 가는 줄. 승인은 회장과 부회장이 한다.
class JoinRequestsRow extends StatelessWidget {
  const JoinRequestsRow({super.key, required this.count, required this.grade, required this.onTap});

  final int count;
  final ClubGrade? grade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isStaff = grade == ClubGrade.staff;
    return ClubTapRow(
      title: '가입 신청 $count명',
      about: isStaff ? '회장과 부회장이 승인할 수 있어요' : '',
      state: isStaff ? '' : '승인할지 정해 주세요',
      isTodo: true,
      onTap: onTap,
    );
  }
}

/// 초대 링크로 온 가입 신청. [isLeader](회장과 부회장)만 승인하고 거절한다.
class JoinRequests extends StatefulWidget {
  const JoinRequests({
    super.key,
    required this.requests,
    required this.isLeader,
    required this.isBusy,
    required this.picked,
    required this.onPicked,
    required this.onApprove,
    required this.onReject,
    required this.onApproveAll,
  });

  final List<ClubJoinRequest> requests;
  final bool isLeader;
  final bool isBusy;

  /// 고르고 있지 않으면 null이다.
  final Set<String>? picked;
  final ValueChanged<Set<String>?> onPicked;
  final ValueChanged<ClubJoinRequest> onApprove;
  final ValueChanged<ClubJoinRequest> onReject;
  final VoidCallback onApproveAll;

  @override
  State<JoinRequests> createState() => _JoinRequestsState();
}

class _JoinRequestsState extends State<JoinRequests> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final JoinRequests(:requests, :isLeader, :isBusy, :picked, :onPicked) = widget;
    final isMany = isLeader && requests.length > 1;
    final shown = _more || picked != null ? requests : requests.take(_first).toList();
    final isAll = picked != null && requests.every((it) => picked.contains(it.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    text: '가입 신청',
                    children: [
                      if (requests.isNotEmpty)
                        TextSpan(
                          text: ' ${requests.length}명',
                          style: TextStyle(color: context.colors.fgBrand),
                        ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            if (isMany)
              AppLinkButton(
                label: picked == null ? '여러 명 고르기' : '그만 고르기',
                onPressed: () => onPicked(picked == null ? const {} : null),
              ),
          ],
        ),
        if (requests.isEmpty) const ClubNote('새 신청이 오면 여기에 보여요.'),
        if (requests.isNotEmpty && !isLeader) const ClubNote('회장과 부회장이 승인할 수 있어요.'),
        if (picked != null)
          ClubChoice(
            label: '모두 고르기',
            selected: isAll,
            many: true,
            onTap: () => onPicked(isAll ? const {} : {for (final it in requests) it.id}),
          ),
        for (final it in shown)
          if (picked != null)
            ClubChoice(
              label: it.name,
              about: _about(it),
              selected: picked.contains(it.id),
              many: true,
              onTap: () => onPicked(picked.contains(it.id) ? ({...picked}..remove(it.id)) : {...picked, it.id}),
            )
          else ...[
            const SizedBox(height: AppSpace.s12),
            Text(keepWords(it.name), style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
            Text(keepWords(_about(it)), style: Theme.of(context).textTheme.bodyMedium),
            if (isLeader)
              JoinButtons(
                name: it.name,
                onReject: isBusy ? null : () => widget.onReject(it),
                onApprove: isBusy ? null : () => widget.onApprove(it),
              ),
          ],
        if (shown.length < requests.length)
          Center(
            child: AppLinkButton(
              label: '${requests.length - shown.length}명 더 보기',
              onPressed: () => setState(() => _more = true),
            ),
          ),
        if (isMany && picked == null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            child: AppButton(
              label: '${requests.length}명 모두 승인하기',
              neutral: true,
              onPressed: isBusy ? null : widget.onApproveAll,
            ),
          ),
      ],
    );
  }

  String _about(ClubJoinRequest it) => '${[it.studentId, ?it.major].join(' · ')}\n${requestedText(it.requestedAt)}';
}

/// 거절과 승인 버튼. [name]은 화면 낭독기가 누구의 버튼인지 읽게 한다.
class JoinButtons extends StatelessWidget {
  const JoinButtons({
    super.key,
    this.name,
    this.rejectLabel = '거절하기',
    this.approveLabel = '승인하기',
    required this.onReject,
    required this.onApprove,
  });

  final String? name;
  final String rejectLabel;
  final String approveLabel;
  final VoidCallback? onReject;
  final VoidCallback? onApprove;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, VoidCallback? onPressed, {required bool neutral}) {
      final child = AppButton(label: label, neutral: neutral, onPressed: onPressed);
      return Expanded(
        child: name == null
            ? child
            : Semantics(
                label: '$name 님 $label',
                button: true,
                enabled: onPressed != null,
                onTap: onPressed,
                excludeSemantics: true,
                child: child,
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        spacing: AppSpace.s8,
        children: [button(rejectLabel, onReject, neutral: true), button(approveLabel, onApprove, neutral: false)],
      ),
    );
  }
}

/// 거절하면서 학생에게 보낼 글을 적는다. 거절하기를 누르면 그 글로 닫힌다.
class JoinRejectSheet extends StatefulWidget {
  const JoinRejectSheet({super.key, required this.names, required this.reason});

  /// "서누리 님", "3명".
  final String names;
  final String reason;

  @override
  State<JoinRejectSheet> createState() => _JoinRejectSheetState();
}

class _JoinRejectSheetState extends State<JoinRejectSheet> {
  late final _reason = TextEditingController(text: widget.reason);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClubSheet(
    title: '${widget.names}의 신청을 거절할까요?',
    about: '‘이번에는 함께하지 못했어요’라는 결과와 이 글을 학생에게 보여 줘요. 학생은 다시 신청할 수 있어요.',
    actionLabel: '거절하기',
    onAction: () => Navigator.pop(context, _reason.text.trim()),
    children: [ClubTextArea(label: '학생에게 보낼 글', controller: _reason, maxLength: 200, lines: 4, onChanged: (_) {})],
  );
}
