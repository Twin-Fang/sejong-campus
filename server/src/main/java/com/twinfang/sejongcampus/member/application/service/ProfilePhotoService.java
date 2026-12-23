package com.twinfang.sejongcampus.member.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.ProfileReportRepository;
import com.twinfang.sejongcampus.member.infrastructure.storage.ProfilePhotoStorage;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class ProfilePhotoService {

  private final MemberService memberService;
  private final WorkerClient workerClient;
  private final ProfilePhotoStorage profilePhotoStorage;
  private final ProfileReportRepository profileReportRepository;

  public void update(UUID memberId, byte[] image) {
    memberService.getMember(memberId);
    profilePhotoStorage.save(memberId, workerClient.convertProfilePhoto(image));
    profileReportRepository.reopenIfHidden(memberId);
  }

  public void delete(UUID memberId) {
    profilePhotoStorage.delete(memberId);
    profileReportRepository.reopenIfHidden(memberId);
  }

  // 내 사진은 공개하기 전에도 볼 수 있다
  public Resource get(UUID memberId, UUID viewerId) {
    if (!memberId.equals(viewerId)) {
      memberService.getPublishedMember(memberId);
    }
    return profilePhotoStorage.find(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
