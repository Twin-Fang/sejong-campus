package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubAffiliation;
import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.club.core.ClubPhone;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository.RosterRow;
import com.twinfang.sejongcampus.eligibility.core.EligibilityJudge;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/** entries는 명부에 드는 사람, excluded는 확인한 뒤 휴학, 졸업, 수료로 빠진 사람이다. askedOn은 확인을 마지막으로 부탁한 날이다 */
public record ClubRosterResponse(Summary summary, List<Entry> entries, List<Entry> excluded, LocalDate askedOn) {

  private static final Set<String> EXCLUDED = Set.of("휴학", "졸업", "수료");

  /** 확인하지 않은 사람의 재학 상태를 짐작할 수 있는 수는 넣지 않는다 */
  public record Summary(int listed, long unconfirmed, long corrections, int excluded) {
  }

  /** id는 명단의 줄이다. track은 계열이다. enrollmentStatus는 본인이 확인하기 전에는 null이다. edited는 운영진이 계열과 학과를 고쳤는지다. phone은 본인이 아직 적지 않았으면 null이다 */
  public record Entry(UUID id, String studentId, String name, String track, String department, boolean edited, ClubGrade grade,
      boolean confirmed, String enrollmentStatus, String correction, String phone) {

    private static Entry from(RosterRow row) {
      ClubAffiliation affiliation = affiliationOf(row);
      boolean confirmed = row.confirmedAt() != null;
      return new Entry(row.id(), row.studentId(), row.name(), affiliation.track(), affiliation.department(), row.track() != null, row.grade(),
          confirmed, confirmed ? row.enrollmentStatus() : null, row.correction(), ClubPhone.format(row.phone()));
    }
  }

  public static ClubRosterResponse of(List<RosterRow> rows, LocalDate askedOn) {
    Map<Boolean, List<Entry>> entries = rows.stream().map(Entry::from).collect(Collectors.partitioningBy(ClubRosterResponse::isExcluded));
    List<Entry> listed = entries.get(false);
    List<Entry> excluded = entries.get(true);
    return new ClubRosterResponse(new Summary(listed.size(), listed.stream().filter(entry -> !entry.confirmed()).count(),
        listed.stream().filter(entry -> entry.correction() != null).count(), excluded.size()), listed, excluded, askedOn);
  }

  static ClubAffiliation affiliationOf(RosterRow row) {
    return row.track() == null ? ClubAffiliation.of(row.major()) : new ClubAffiliation(row.track(), row.department());
  }

  // 확인 전에는 재학 상태가 비어 있어 늘 명부에 든다
  private static boolean isExcluded(Entry entry) {
    String enrollment = EligibilityJudge.enrollmentOf(entry.enrollmentStatus());
    return enrollment != null && EXCLUDED.contains(enrollment);
  }
}
