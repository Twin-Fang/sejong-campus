package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubEventStatus;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 행사. status는 보고 있는 동아리가 여는 곳인지, 초대받은 곳인지다. PENDING은 운영진에게만 보인다.
 * answerUntil이 null이면 시작할 때까지 답을 받는다. answerOpen이 참이면 지금 답할 수 있다. myAttending은 답하기 전이면 null이다.
 * counts는 답을 받지 않거나 아직 수락하지 않았으면 null이다. remindedOn은 운영진에게만, people은 운영진이 하나를 열 때만 준다.
 * form이 있으면 신청서로 참석을 받는 행사다. review는 여는 동아리의 운영진이 하나를 열 때만 준다
 */
public record ClubEventResponse(UUID id, String name, String place, Instant startsAt, Instant endsAt, String description, boolean canceled,
    boolean answerable, Instant answerUntil, boolean answerOpen, Boolean myAttending, ClubEventStatus status, List<EventClub> clubs,
    Counts counts, LocalDate remindedOn, People people,
    ClubEventFormResponse form, MyEventApplicationResponse myApplication, Review review) {

  /** 여는 동아리가 맨 앞이다. 대기와 거절은 여는 동아리의 운영진에게만 보인다. attending은 counts가 null이면 null이다 */
  public record EventClub(UUID clubId, String name, ClubEventStatus status, Integer attending) {
  }

  /** 함께하는 모든 동아리를 합쳐 한 사람을 한 번만 센다 */
  public record Counts(int total, int attending, int absent) {
  }

  /** 여는 동아리의 운영진은 참석하는 모두를, 불참과 답하지 않은 사람은 자기 동아리만 본다. 초대받은 동아리의 운영진은 모두 자기 동아리만 본다 */
  public record People(List<Attendee> attending, List<Attendee> absent, List<Attendee> unanswered) {
  }

  /** waiting은 참가비를 확인할 사람 수다. locked면 신청이나 참가비 기록이 있어 질문과 금액을 바꿀 수 없다 */
  public record Review(long applied, long waiting, boolean locked) {
  }

  public record Attendee(ClubPersonResponse person, String clubName) {
  }
}
