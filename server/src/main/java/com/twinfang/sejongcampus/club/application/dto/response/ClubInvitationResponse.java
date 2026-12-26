package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository.MyRequest;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.UUID;

/**
 * 초대 링크를 연 학생이 보는 동아리. joined는 이미 부원이나 운영진인지, accepting은 지금 가입 신청을 받는지다. opensAt은 모집에 맞춰 다시 받기 시작할 때이고, 받고 있거나 정해지지 않았으면 null이다.
 * request는 기다리거나 거절된 내 신청이고, 없으면 null이다
 */
public record ClubInvitationResponse(UUID clubId, String name, FileResponse logo, boolean joined, boolean accepting, Instant opensAt, MyRequest request) {
}
