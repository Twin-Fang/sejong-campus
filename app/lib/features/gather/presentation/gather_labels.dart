import '../../../core/format.dart';
import '../../market/presentation/market_labels.dart' show seatsLeftText;
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/gathering.dart';

// 웹(web/lib/gather.ts)과 같은 글이다.

const gatherPath = '/community/gather';
const calendarPath =
    'M6 6h12a1.5 1.5 0 0 1 1.5 1.5v10A1.5 1.5 0 0 1 18 19H6a1.5 1.5 0 0 1-1.5-1.5v-10A1.5 1.5 0 0 1 6 6ZM8.5 4v4M15.5 4v4M4.5 11h15';

/// 공모전 화면에서 여는 글 올리기. 제목과 마감을 채워 둔다.
String contestGatherPath(String title, DateTime? applyEnd) => Uri(
  path: '$gatherPath/write',
  queryParameters: {
    'type': GatherType.contest.code,
    'title': '${title.length > 80 ? title.substring(0, 80) : title} 같이 나가요',
    if (applyEnd != null) 'until': applyEnd.toIso8601String().substring(0, 10),
  },
).toString();

extension GatherTypeLook on GatherType {
  String get icon => switch (this) {
    GatherType.meal => 'M7 4v16M4 4v4a3 3 0 0 0 6 0V4M17 20v-6M17 14V4c-2 1-3 3.2-3 6v4Z',
    GatherType.taxi => 'M5 16v-4.5L7 7h10l2 4.5V16ZM5 11.5h14M10 7V4.5h4V7M7 16v2.5M17 16v2.5M8 13.8v.1M16 13.8v.1',
    GatherType.project => 'm12 4 8 4-8 4-8-4ZM4 12l8 4 8-4M4 16l8 4 8-4',
    GatherType.contest =>
      'M8 4h8v6a4 4 0 0 1-8 0ZM8 6H4.5A3.5 3.5 0 0 0 8 10M16 6h3.5a3.5 3.5 0 0 1-3.5 4M12 14v4M8.5 20h7',
    GatherType.study => 'M12 7C10 5.4 7.3 5 4 5v13c3.3 0 6 .4 8 2 2-1.6 4.7-2 8-2V5c-3.3 0-6 .4-8 2ZM12 7v13',
    GatherType.course => 'm12 5 9.5 4.5L12 14 2.5 9.5ZM6.5 11.5V17c1.5 1.3 3.3 2 5.5 2s4-.7 5.5-2v-5.5',
    GatherType.hobby => 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 4v16M4 12h16',
    GatherType.etc => 'M6 12v.1M12 12v.1M18 12v.1',
  };

  /// 종류를 고를 때의 한 줄.
  String get hint => switch (this) {
    GatherType.meal => '같이 밥 먹을 사람을 구해요',
    GatherType.taxi => '같은 곳으로 갈 사람과 요금을 나눠요',
    GatherType.project => '함께 만들 팀원을 찾아요',
    GatherType.contest => '같이 나갈 팀원을 찾아요',
    GatherType.study => '같이 공부할 사람을 모아요',
    GatherType.course => '같은 과목 학생과 팀을 짜요',
    GatherType.hobby => '같이 운동하고 놀 사람을 구해요',
    GatherType.etc => '그 밖에 같이 하고 싶은 일이에요',
  };

  /// 글이 없을 때의 말.
  String get firstText => switch (this) {
    GatherType.meal => '같이 먹을 자리를 열어 보세요',
    GatherType.taxi => '첫 택시를 불러 보세요',
    GatherType.project => '첫 프로젝트를 열어 보세요',
    GatherType.contest => '같이 나갈 사람을 찾아보세요',
    GatherType.study => '첫 스터디를 열어 보세요',
    GatherType.course => '팀플을 같이할 사람을 찾아보세요',
    GatherType.hobby => '같이 놀 사람을 찾아보세요',
    GatherType.etc => '같이 하고 싶은 일을 올려 보세요',
  };
}

/// 한 사람 몫. 나누어떨어지지 않으면 100원 단위로 올린다.
int shareOf(int fare, int people) => (fare / people / 100).ceil() * 100;

String wonText(int amount) => '${commaText(amount)}원';

/// "24학번 숲환경학과 한**"에서 학과를 뺀 이름. 자리 아래의 좁은 칸에 쓴다.
String seatName(String name) {
  final words = name.split(' ');
  return words.length > 2 ? '${words.first} ${words.last}' : name;
}

extension GatheringLabel on Gathering {
  /// "다시 참여할 수 있어요"의 낱말. 지원받는 글이면 지원이다.
  String get joinWord => isApproval ? '지원' : '참여';

  /// "오늘 12:30", "1월 3일까지".
  String get timeText {
    if (type.isMeeting) return whenText(deadline);
    return '${isToday(deadline) && clockText(deadline) != '23:59' ? whenText(deadline) : dayText(deadline)}까지';
  }

  /// 제목 아래의 한 줄.
  String get aboutText {
    if (roles.isNotEmpty) {
      final wanted = [
        for (final role in roles)
          if (role.count < role.capacity) '${role.name} ${role.capacity - role.count}명',
      ].join(', ');
      return wanted.isEmpty ? '모든 역할이 정해졌어요' : '$wanted을 찾아요';
    }
    if (type == GatherType.course) return '$courseName $section분반${isSectionOnly ? '에게만 보여요' : ''}';
    return place;
  }

  /// "지금 2명 · 함께 타면 한 사람 3,200원". 이미 탔으면 지금 인원으로 나눈다.
  String get fareText {
    final people = '지금 $participantCount명', fare = this.fare;
    if (fare == null) return people;
    if (!isMine && !isJoined && !isClosed) {
      return '$people · 함께 타면 한 사람 ${wonText(shareOf(fare, participantCount + 1))}';
    }
    return participantCount > 1
        ? '$people · 한 사람 ${wonText(shareOf(fare, participantCount))}'
        : '$people · 예상 요금 ${wonText(fare)}';
  }

  /// 글의 지금 상태. isOn이면 아직 모으고 있거나 내가 함께한다.
  ({String label, bool isOn}) get state {
    if (isClosed && !isFinished && isFull && !hasMet) return (label: '모두 모였어요', isOn: isJoined || isMine);
    if (isClosed) return (label: '모집을 마쳤어요', isOn: false);
    if (isJoined) return (label: type == GatherType.taxi ? '같이 타요' : '함께해요', isOn: true);
    if (isApplied) return (label: '지원했어요', isOn: true);
    return (label: type.hasRoles ? '팀원을 찾고 있어요' : '모집 중', isOn: true);
  }

  /// 남은 자리나, 끝났으면 그 까닭.
  String get seatsText => isClosed ? state.label : seatsLeftText(seatsLeft);
}
