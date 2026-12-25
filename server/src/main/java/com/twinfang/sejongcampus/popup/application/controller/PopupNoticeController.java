package com.twinfang.sejongcampus.popup.application.controller;

import com.twinfang.sejongcampus.popup.application.dto.response.PopupNoticeResponse;
import com.twinfang.sejongcampus.popup.application.service.PopupNoticeService;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/app/popup-notices")
@RequiredArgsConstructor
public class PopupNoticeController {

  private final PopupNoticeService popupNoticeService;

  @GetMapping
  public List<PopupNoticeResponse> getOpenNotices() {
    return popupNoticeService.getOpenNotices();
  }
}
