package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubAccess;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.response.EventHostResponse;
import com.twinfang.sejongcampus.event.core.EventHostType;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryGroupRepository;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 행사를 올리고 맡을 수 있는 곳. 동아리는 동아리의 운영진 권한을, 단체는 관리자가 정한 사람을 따른다 */
@Component
@RequiredArgsConstructor
class EventHosts {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final EntryGroupRepository groupRepository;

  void requireManager(EventHostType type, UUID hostId, UUID memberId) {
    switch (type) {
      case CLUB -> clubAccess.requireManager(hostId, memberId);
      case GROUP -> {
        if (!groupRepository.isManager(hostId, memberId)) {
          throw new CustomException(ErrorCode.ENTRY_MANAGER_ONLY);
        }
      }
    }
  }

  List<EventHostResponse> findManaged(UUID memberId) {
    return Stream.concat(
        groupRepository.findManaged(memberId).stream().map(it -> new EventHostResponse(EventHostType.GROUP, it.id(), it.name())),
        clubMemberRepository.findManaged(memberId).stream().map(it -> new EventHostResponse(EventHostType.CLUB, it.clubId(), it.name())))
        .toList();
  }
}
