package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.core.RecruitProcess;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Objects;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.DynamicUpdate;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.annotations.SQLRestriction;
import org.hibernate.type.SqlTypes;

/** 모집 글과 소식. 소식의 시작하는 날은 행사가 열리는 날이고 없을 수 있다 */
// 다른 관리자가 숨기는 것과 겹쳐도 지운 표시를 덮어쓰지 않게 바뀐 칸만 저장한다
@DynamicUpdate
@SQLRestriction("deleted_at IS NULL")
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubPost extends BaseEntity {

  // 지원서를 모르는 옛 앱은 링크가 없는 글에서 이 문구만 보여 준다
  private static final String IN_APP_METHOD = "세종캠퍼스에서 지원서를 받아요. 앱을 새 버전으로 바꾸거나 웹에서 열면 지원할 수 있어요.";

  private static final LocalTime DAY_END = LocalTime.of(23, 59);

  @Column(nullable = false, updatable = false)
  private UUID clubId;

  // 탈퇴하면 비어 있다
  @Column(updatable = false)
  private UUID memberId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private ClubPostType type;

  @Column(nullable = false)
  private String title;

  @Column(nullable = false)
  private String content;

  private LocalDate startsOn;

  // 모집 글에만 있다. 비어 있으면 하루 전체로 본다
  private LocalTime startsTime;

  private LocalDate endsOn;

  private LocalTime endsTime;

  private String target;

  private String applyMethod;

  private String linkUrl;

  // 세종캠퍼스로 지원서를 받지 않으면 null이다
  @JdbcTypeCode(SqlTypes.JSON)
  private List<RecruitQuestion> applyQuestions;

  // 세종캠퍼스로 지원서를 받는 글에만 있다. 이 칸이 생기기 전의 글은 비어 있다
  @Enumerated(EnumType.STRING)
  private RecruitProcess recruitProcess;

  private Instant hiddenAt;

  private String hiddenBy;

  private Instant deletedAt;

  public ClubPost(UUID clubId, UUID memberId, ClubPostRequest request) {
    this.clubId = clubId;
    this.memberId = memberId;
    this.type = request.type();
    update(request);
  }

  public void update(ClubPostRequest request) {
    this.title = request.title();
    this.content = request.content();
    if (changesPeriod(request)) {
      this.startsOn = request.startsOn();
      this.endsOn = request.endsOn();
      this.startsTime = request.startsTime();
      this.endsTime = request.endsTime();
    }
    this.target = request.target();
    if (changesForm(request)) {
      this.applyQuestions = request.toQuestions();
    }
    this.recruitProcess = nextProcess(request);
    this.applyMethod = isInApp() ? IN_APP_METHOD : request.applyMethod();
    this.linkUrl = isInApp() ? null : request.linkUrl();
  }

  public Instant getStartsAt() {
    return RecruitStatus.startsAt(startsOn, startsTime);
  }

  public Instant getEndsAt() {
    return RecruitStatus.endsAt(endsOn, endsTime);
  }

  /** 모집 기간이 달라지는지. 시각이 없는 옛 글을 고치면 화면이 00:00과 23:59를 채워 보내므로 같은 것으로 본다 */
  public boolean changesPeriod(ClubPostRequest request) {
    return !Objects.equals(startsOn, request.startsOn()) || !Objects.equals(endsOn, request.endsOn())
        || !Objects.requireNonNullElse(startsTime, LocalTime.MIDNIGHT).equals(Objects.requireNonNullElse(request.startsTime(), LocalTime.MIDNIGHT))
        || !Objects.requireNonNullElse(endsTime, DAY_END).equals(Objects.requireNonNullElse(request.endsTime(), DAY_END));
  }

  /** 모집 글의 지금 상태. 소식에는 쓰지 않는다 */
  public RecruitStatus getRecruitStatus() {
    return RecruitStatus.of(getStartsAt(), getEndsAt(), Instant.now());
  }

  /** 부원을 뽑는 방식. 세종캠퍼스로 지원서를 받을 때만 쓴다 */
  public RecruitProcess getProcess() {
    return Objects.requireNonNullElse(recruitProcess, RecruitProcess.DOCUMENT);
  }

  public boolean changesProcess(ClubPostRequest request) {
    return Objects.requireNonNullElse(nextProcess(request), RecruitProcess.DOCUMENT) != getProcess();
  }

  // 옛 앱은 뽑는 방식을 보내지 않는다. 그때는 지금 방식을 그대로 둔다
  private RecruitProcess nextProcess(ClubPostRequest request) {
    boolean inApp = request.applyType() == null ? isInApp() : request.toQuestions() != null;
    return inApp ? Objects.requireNonNullElse(request.recruitProcess(), getProcess()) : null;
  }

  public boolean isInApp() {
    return applyQuestions != null;
  }

  /** 지원 방법이나 질문이 달라지는지. 옛 앱처럼 지원 방법을 보내지 않으면 지금 지원서를 그대로 둔다 */
  public boolean changesForm(ClubPostRequest request) {
    if (request.applyType() == null) {
      return false;
    }
    List<RecruitQuestion> next = request.toQuestions();
    if (next == null || applyQuestions == null) {
      return next != applyQuestions;
    }
    return !RecruitQuestion.isSame(next, applyQuestions);
  }

  public void delete() {
    this.deletedAt = Instant.now();
  }

  public void changeHidden(boolean hidden, String adminName) {
    this.hiddenAt = hidden ? Instant.now() : null;
    this.hiddenBy = hidden ? adminName : null;
  }
}
