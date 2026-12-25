import '../../classroom/presentation/classroom_labels.dart';
import '../domain/entities/space.dart';

/// 여기에서 취소하거나 볼 수 없는 예약은 학교 화면에서 한다.
const libraryUrl = 'https://library.sejong.ac.kr/relation/studyroom';

/// 스터디룸 04, S-Lounge SL9
String spaceLabel(SpaceKind kind, String room) => '${kind.label} $room';

/// 12월 28일(월) 10:00~12:00
String spaceTimeLabel(SpaceSlot slot) => timeLabel(slot.date, '${slot.start}:00', '${slot.start + slot.hours}:00');

extension SpaceReservationLabels on SpaceReservation {
  String get label => spaceLabel(kind, room);

  /// 학술정보원 4층 스터디룸 04
  String get place => '학술정보원 ${kind.floor}층 $label';

  String get time => timeLabel(date, start, end);

  /// 게이트를 지나야 하는 때. 정각에 시작하므로 20분만 붙인다.
  String get gateTime => '${start.substring(0, 2)}:20';
}

extension SpaceStatusLabel on SpaceStatus {
  String get label => switch (this) {
    SpaceStatus.reserved => '',
    SpaceStatus.used => '다 썼어요',
    SpaceStatus.canceled => '취소했어요',
    SpaceStatus.noShow => '예약부도',
  };
}
