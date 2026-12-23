import '../domain/entities/notice.dart';
import '../domain/entities/notice_detail.dart';
import 'notice_labels.dart';

// 웹(web/components/Icon.tsx)의 선. LineIcon으로 그린다.
const checkIcon = 'M5 12.5l4.5 4.5L19 7.5';
const noIcon = 'M7 7l10 10M17 7L7 17';
const unknownIcon = 'M9 9.2a3 3 0 1 1 4.3 2.7c-.8.4-1.3 1-1.3 1.9M12 17.6v.1';
const _clockIcon = 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 7.5V12l3 2';
const _personIcon = 'M12 5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7zM5 20a7 7 0 0 1 14 0';

/// 공지 상세 맨 위의 판정: 굵은 한 줄과 그 아래 설명. [off]면 흐리게 그린다.
class VerdictLine {
  const VerdictLine(this.iconPath, this.title, {this.note = '', this.off = false, this.needsLogin = false});

  final String iconPath;
  final String title;
  final String note;
  final bool off;
  final bool needsLogin;
}

VerdictLine verdictLine(NoticeDetail detail, {required bool loggedIn}) {
  final NoticeDetail(:notice, :applyState, :event, :eligibility, :verdict) = detail;
  if (notice.status != NoticeStatus.current) return VerdictLine(_clockIcon, notice.status.label, off: true);
  if (applyState == ApplyState.closed) {
    final note = event == null ? '' : '행사는 ${monthDay(DateTime.parse(event.start))}에 열려요';
    return VerdictLine(_clockIcon, '신청이 끝났어요', note: note, off: true);
  }
  // 조건을 뽑지 않은 것과 조건이 없는 것은 다르다
  if (!detail.analyzed) {
    return const VerdictLine(unknownIcon, '지원 조건을 아직 확인하지 못했어요', note: '원문에서 확인해 주세요', off: true);
  }
  final all = [for (final group in eligibility) ...group.conditions];
  if (all.isEmpty) return const VerdictLine(unknownIcon, '원문에 지원 조건이 따로 적혀 있지 않아요', off: true);
  if (!loggedIn) {
    return const VerdictLine(_personIcon, '로그인하면 내가 지원할 수 있는지 알려 드려요', note: '학과, 학년, 재학 상태로 확인해요', needsLogin: true);
  }
  if (verdict == null) {
    return const VerdictLine(unknownIcon, '지금은 지원할 수 있는지 확인하지 못했어요', note: '아래 조건을 원문과 함께 확인해 주세요', off: true);
  }
  final start = notice.applyStart;
  final later = applyState == ApplyState.notYet && start != null ? '${monthDay(start)}부터 신청할 수 있어요' : '';
  String join(String note) => [note, later].where((s) => s.isNotEmpty).join(' · ');
  switch (verdict) {
    case Verdict.notEligible:
      return VerdictLine(noIcon, verdict.label, note: join('아래에서 다른 조건을 볼 수 있어요'), off: true);
    case Verdict.eligible:
      final ok = eligibility.where((g) => g.verdict == Verdict.eligible).map((g) => g.program).nonNulls.join(', ');
      final note = eligibility.length > 1
          ? '프로그램 ${eligibility.length}개 가운데 $ok에 지원할 수 있어요'
          : (all.length == 1 ? '조건 1개가 맞아요' : '조건 ${all.length}개가 모두 맞아요');
      return VerdictLine(checkIcon, verdict.label, note: join(note));
    case Verdict.check:
      // 내가 값을 넣으면 풀리는 조건뿐이면 그렇게 말하고, 아니면 원문에서 볼 조건의 수를 말한다
      final unknown = all.where((c) => c.result == ConditionResult.unknown).toList();
      final fills = unknown.map(fillLabel).toSet();
      final note = fills.length == 1 && fills.first != null
          ? '${fills.first == '평점 넣기' ? '평점을' : '어학 점수를'} 넣으면 바로 확인해 드려요'
          : '아래 조건 ${unknown.length}개를 원문에서 확인해 주세요';
      return VerdictLine(unknownIcon, verdict.label, note: join(note));
  }
}

/// 내가 값을 넣으면 풀리는 조건이면 넣기 버튼의 글, 아니면 null.
String? fillLabel(Condition condition) {
  if (condition.result != ConditionResult.unknown || (condition.basis?.isNotEmpty ?? false)) return null;
  return switch (condition.field) {
    'GPA' => '평점 넣기',
    'LANGUAGE' => '어학 점수 넣기',
    _ => null,
  };
}
