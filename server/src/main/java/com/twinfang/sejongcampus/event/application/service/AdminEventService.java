package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.response.EventStatusResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/** 관리자가 모든 행사를 보고 취소한다. 단체와 맡을 사람은 공식 계정에서 정한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminEventService {

  private final EntryEventRepository eventRepository;
  private final EntryMethods entryMethods;
  private final EventHostService eventHostService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<EventSummaryResponse> getEvents(int page, int size) {
    return eventRepository.findAll(PageRequest.of(page, size))
        .map(event -> EventSummaryResponse.of(event, entryMethods.get(event.method()), null));
  }

  @Transactional(readOnly = true)
  public EventStatusResponse getStatus(UUID eventId) {
    return eventHostService.getStatus(eventRepository.find(eventId).orElseThrow(this::notFound));
  }

  // 취소한 뒤 접수가 새로 읽어야 해서 취소가 먼저 저장되게 한다
  @Transactional(propagation = Propagation.NOT_SUPPORTED)
  public void cancelEvent(UUID eventId, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.ENTRY_EVENT_CANCEL, eventHostService.cancel(eventId));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
