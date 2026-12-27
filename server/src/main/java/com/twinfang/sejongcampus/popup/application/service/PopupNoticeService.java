package com.twinfang.sejongcampus.popup.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.popup.application.dto.request.PopupNoticeRequest;
import com.twinfang.sejongcampus.popup.application.dto.response.AdminPopupNoticeResponse;
import com.twinfang.sejongcampus.popup.application.dto.response.PopupNoticeResponse;
import com.twinfang.sejongcampus.popup.infrastructure.repository.PopupNoticeRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class PopupNoticeService {

  private final PopupNoticeRepository popupNoticeRepository;
  private final AdminActionRepository adminActionRepository;

  public List<PopupNoticeResponse> getOpenNotices() {
    return popupNoticeRepository.findOpen();
  }

  public List<AdminPopupNoticeResponse> getNotices() {
    return popupNoticeRepository.findAll();
  }

  @Transactional
  public void create(PopupNoticeRequest request, String adminName) {
    validatePeriod(request);
    popupNoticeRepository.create(request, adminName);
    adminActionRepository.insert(adminName, AdminActionType.POPUP_NOTICE_CREATE, request.title().strip());
  }

  @Transactional
  public void update(UUID id, PopupNoticeRequest request, String adminName) {
    validatePeriod(request);
    if (!popupNoticeRepository.update(id, request)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    adminActionRepository.insert(adminName, AdminActionType.POPUP_NOTICE_UPDATE, request.title().strip());
  }

  private void validatePeriod(PopupNoticeRequest request) {
    if (!request.endsAt().isAfter(request.startsAt())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "끝나는 때는 시작보다 뒤여야 해요.");
    }
  }
}
