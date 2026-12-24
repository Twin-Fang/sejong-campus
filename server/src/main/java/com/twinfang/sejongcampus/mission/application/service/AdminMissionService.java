package com.twinfang.sejongcampus.mission.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.mission.application.dto.AdminMissionEventResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionEventRequest;
import com.twinfang.sejongcampus.mission.core.EventMethod;
import com.twinfang.sejongcampus.mission.infrastructure.repository.MissionEventRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AdminMissionService {

  private final MissionEventRepository eventRepository;

  public List<AdminMissionEventResponse> getEvents() {
    return eventRepository.findAll();
  }

  public void create(MissionEventRequest request, String createdBy) {
    validate(request);
    eventRepository.create(request, createdBy);
  }

  public void update(UUID id, MissionEventRequest request) {
    validate(request);
    if (!eventRepository.update(id, request)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  // 방식에 따라 필요한 값이 달라 여기서 확인한다
  private void validate(MissionEventRequest request) {
    String problem = !request.endsAt().isAfter(request.startsAt()) ? "끝나는 때는 시작보다 뒤여야 해요."
        : request.method() == EventMethod.LINK && (request.url() == null || !request.url().strip().matches("https://\\S+"))
            ? "https://로 시작하는 주소를 적어 주세요."
        : request.method() == EventMethod.CODE && (request.code() == null || request.code().strip().length() < 4)
            ? "코드는 4자 이상으로 적어 주세요."
        : null;
    if (problem != null) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, problem);
    }
  }
}
