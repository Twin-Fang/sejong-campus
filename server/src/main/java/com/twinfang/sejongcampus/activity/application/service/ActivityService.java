package com.twinfang.sejongcampus.activity.application.service;

import com.twinfang.sejongcampus.activity.application.dto.response.SavedNoticeResponse;
import com.twinfang.sejongcampus.activity.infrastructure.repository.SavedNoticeRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class ActivityService {

  private final SavedNoticeRepository savedNoticeRepository;
  private final NoticeRepository noticeRepository;
  private final MemberService memberService;

  @Transactional(readOnly = true)
  public List<SavedNoticeResponse> getSaves(UUID memberId) {
    return savedNoticeRepository.findAllWithNotice(memberId).stream()
        .map(SavedNoticeResponse::from)
        .toList();
  }

  public void save(UUID memberId, UUID noticeId) {
    requireMemberAndNotice(memberId, noticeId);
    savedNoticeRepository.save(memberId, noticeId);
  }

  public void unsave(UUID memberId, UUID noticeId) {
    requireNotice(noticeId);
    savedNoticeRepository.delete(memberId, noticeId);
  }

  public void recordView(UUID memberId, UUID noticeId) {
    requireMemberAndNotice(memberId, noticeId);
    savedNoticeRepository.recordView(memberId, noticeId);
  }

  // 탈퇴한 회원의 남은 토큰으로 쓰면 FK 오류(500)가 나므로 먼저 401로 거른다
  private void requireMemberAndNotice(UUID memberId, UUID noticeId) {
    memberService.getMember(memberId);
    requireNotice(noticeId);
  }

  private void requireNotice(UUID noticeId) {
    if (!noticeRepository.existsById(noticeId)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }
}
