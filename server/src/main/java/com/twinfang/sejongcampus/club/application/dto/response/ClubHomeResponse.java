package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.club.core.ClubTaskType;
import java.util.List;
import java.util.UUID;

/**
 * 부원이 보는 동아리의 첫머리. grade는 부원이면 null이다. notices는 최근 공지, events는 다가오는 행사(가까운 것부터),
 * polls는 진행 중인 투표다. 셋은 모두 목록 API와 같은 모양이고 앞의 몇 개만 준다
 */
public record ClubHomeResponse(UUID clubId, String name, ClubGrade grade, int memberCount, int unreadNotices, List<Task> tasks,
    List<ClubNoticeResponse> notices, List<ClubEventResponse> events, List<ClubPollResponse> polls) {

  /** id는 안내, 행사나 투표의 id이고, title은 그 제목이나 질문이다. 명부 확인이면 둘 다 null이다 */
  public record Task(ClubTaskType type, UUID id, String title) {
  }
}
