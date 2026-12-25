package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterEditRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterAskedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterResponse.Entry;
import com.twinfang.sejongcampus.club.application.dto.response.MyClubRosterResponse;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository.RosterRow;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 총동아리연합회에 내는 부원 명부. 회원 정보로 채우고 부원이 직접 확인한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubRosterService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubRosterRepository rosterRepository;
  private final ClubRepository clubRepository;
  private final ApplicationEventPublisher eventPublisher;

  public record RosterFile(String name, String content) {
  }

  @Transactional(readOnly = true)
  public MyClubRosterResponse getMine(UUID clubId, UUID memberId) {
    clubAccess.requireMember(clubId, memberId);
    return MyClubRosterResponse.of(clubName(clubId), rosterRepository.find(clubId, memberId).orElseThrow(this::notFound));
  }

  /** 확인하면 운영진에게 재학 상태가 보인다 */
  public void confirm(UUID clubId, UUID memberId) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireMember(clubId, memberId);
    rosterRepository.confirm(clubId, memberId);
  }

  public void requestCorrection(UUID clubId, UUID memberId, String message) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireMember(clubId, memberId);
    rosterRepository.requestCorrection(clubId, memberId, message.strip());
  }

  @Transactional(readOnly = true)
  public ClubRosterResponse getRoster(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getRoster(clubId);
  }

  @Transactional(readOnly = true)
  public RosterFile download(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return download(clubId);
  }

  public ClubRosterAskedResponse ask(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return ask(clubId);
  }

  /** id는 회원이 아니라 명부의 줄이다 */
  public void edit(UUID clubId, UUID id, UUID managerId, ClubRosterEditRequest request) {
    clubAccess.requireManager(clubId, managerId);
    edit(clubId, id, request);
  }

  public void reset(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    reset(clubId, id);
  }

  public void resolveCorrection(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    resolveCorrection(clubId, id);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  ClubRosterResponse getRoster(UUID clubId) {
    return ClubRosterResponse.of(rosterRepository.findAll(clubId), rosterRepository.findAskedOn(clubId).orElse(null));
  }

  RosterFile download(UUID clubId) {
    List<Entry> entries = getRoster(clubId).entries();
    Stream<String> lines = IntStream.range(0, entries.size()).mapToObj(index -> {
      Entry entry = entries.get(index);
      return toLine(String.valueOf(index + 1), entry.track(), entry.department(), entry.studentId(), entry.name(),
          entry.confirmed() ? "확인" : "확인 전");
    });
    // BOM이 있어야 엑셀이 한글을 깨뜨리지 않는다
    String content = Stream.concat(Stream.of(toLine("번호", "계열", "학과", "학번", "이름", "확인 여부")), lines)
        .collect(Collectors.joining("", "\uFEFF", ""));
    return new RosterFile("%s_명부_%s.csv".formatted(clubName(clubId), LocalDate.now(SEOUL)), content);
  }

  /** 아직 확인하지 않은 사람에게 하루 한 번 알린다. 고칠 점을 남긴 사람은 운영진이 처리할 차례라 뺀다 */
  ClubRosterAskedResponse ask(UUID clubId) {
    clubMemberRepository.lock(clubId);
    LocalDate today = LocalDate.now(SEOUL);
    List<RosterRow> waiting = rosterRepository.findAll(clubId).stream()
        .filter(row -> row.confirmedAt() == null && row.correction() == null).toList();
    if (!waiting.isEmpty()) {
      if (!rosterRepository.markAsked(clubId, today)) {
        throw new CustomException(ErrorCode.CLUB_ROSTER_ALREADY_ASKED);
      }
      String title = clubName(clubId) + " 명부를 확인해 주세요";
      waiting.forEach(row -> eventPublisher.publishEvent(new NotificationRequested(row.memberId(), NotificationKind.CLUB_ROSTER,
          "CLUB_ROSTER:" + clubId + ":" + today, title, "내 정보가 맞는지 보고 알려 주세요.", "/clubs/" + clubId + "/roster/me")));
    }
    return new ClubRosterAskedResponse(waiting.size());
  }

  /** 고친 줄은 본인이 다시 확인한다. 회원의 id를 준다 */
  UUID edit(UUID clubId, UUID id, ClubRosterEditRequest request) {
    UUID memberId = lockPerson(clubId, id);
    rosterRepository.edit(clubId, memberId, request.track(), request.department());
    return memberId;
  }

  UUID reset(UUID clubId, UUID id) {
    UUID memberId = lockPerson(clubId, id);
    rosterRepository.reset(clubId, memberId);
    return memberId;
  }

  UUID resolveCorrection(UUID clubId, UUID id) {
    UUID memberId = lockPerson(clubId, id);
    rosterRepository.resolveCorrection(clubId, memberId);
    return memberId;
  }

  private UUID lockPerson(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    return clubMemberRepository.findPersonId(clubId, id).orElseThrow(this::notFound);
  }

  private String toLine(String... cells) {
    return Stream.of(cells).map(this::toCell).collect(Collectors.joining(",", "", "\r\n"));
  }

  // =, +, -, @로 시작하면 엑셀이 수식으로 실행하므로 앞에 작은따옴표를 붙인다
  private String toCell(String text) {
    String cell = text == null ? "" : text;
    String safe = cell.matches("(?s)\\s*[=+\\-@].*") ? "'" + cell : cell;
    return "\"" + safe.replace("\"", "\"\"") + "\"";
  }

  private String clubName(UUID clubId) {
    return clubRepository.findById(clubId).orElseThrow(this::notFound).getName();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
