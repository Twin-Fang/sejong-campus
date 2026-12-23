package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityRestrictionRepository;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class CommunityRestrictionService {

  private static final DateTimeFormatter UNTIL = DateTimeFormatter.ofPattern("yyyy년 M월 d일 HH:mm").withZone(ZoneId.of("Asia/Seoul"));

  private final CommunityRestrictionRepository restrictionRepository;

  // 이용 제한을 받은 학생이 글과 댓글을 쓰거나 고치지 못하게 막는다. 읽기와 지우기에는 쓰지 않는다
  public void requireWritable(UUID memberId) {
    restrictionRepository.findRestrictedUntil(memberId).ifPresent(until -> {
      throw new CustomException(ErrorCode.COMMUNITY_RESTRICTED,
          "이용 제한을 받아 " + UNTIL.format(until) + "까지 글과 댓글을 쓸 수 없어요. 읽거나 지울 수는 있어요.");
    });
  }
}
