package com.twinfang.sejongcampus.meet.application.dto.response;

import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.Candidate;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.CourseCandidates;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.TeamCandidates;
import java.util.List;

/** 약속에 부를 수 있는 학생. 한 학생이 여러 묶음에 나올 수 있다. LEFT는 이 약속에서 나간 학생이다 */
public record MeetCandidatesResponse(List<Candidate> friends, List<CourseCandidates> courses, List<TeamCandidates> teams) {
}
