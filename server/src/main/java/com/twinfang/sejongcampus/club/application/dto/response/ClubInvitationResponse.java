package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.util.UUID;

/** 초대 링크로 들어가기 전에 보는 동아리. joined는 이미 부원이나 운영진인지다 */
public record ClubInvitationResponse(UUID clubId, String name, FileResponse logo, boolean joined) {
}
