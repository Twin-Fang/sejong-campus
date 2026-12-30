package com.twinfang.sejongcampus.study.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.List;

/**
 * 참여하지 않았으면 joined가 false이고 순위가 비어 있다. me는 상위 100명에 들지 못해도 있고, 0초이거나 관리자가 뺐으면 null이다.
 * myMajor와 myGrade("3학년")는 모르면 null이다
 */
public record StudyRankingResponse(boolean joined, boolean excluded, Instant now, Instant from, String myMajor, String myGrade,
    List<Entry> entries, Entry me) {

  /** 다른 학생에게 보이는 값만 담는다. 시간이 같으면 rank도 같다 */
  public record Entry(int rank, String name, String admissionYear, String major, Avatar avatar, String photoUrl, boolean mine, long seconds) {
  }
}
