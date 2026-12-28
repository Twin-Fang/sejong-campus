package com.twinfang.sejongcampus.groupchat.application.dto.response;

import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.List;
import java.util.UUID;

/** 팀 채팅방에 부를 수 있는 학생. 친구이면서 과목 채팅방에도 함께 있으면 양쪽에 나온다. 전체 학번은 넣지 않는다 */
public record TeamCandidatesResponse(List<Candidate> friends, List<CourseCandidates> courses) {

  public record CourseCandidates(String name, String section, List<Candidate> members) {
  }

  /** 내가 있는 팀 채팅방 하나와 거기에 함께 있는 학생. 약속에 부를 때 쓴다 */
  public record TeamCandidates(String name, List<Candidate> members) {
  }

  public record Candidate(UUID memberId, String name, String admissionYear, String major, Avatar avatar, String photoUrl, CandidateState state) {
  }

  /** LEFT는 이 방에서 나갔던 학생이다. 초대 링크로만 다시 들어온다 */
  public enum CandidateState {
    INVITABLE,
    JOINED,
    LEFT
  }
}
