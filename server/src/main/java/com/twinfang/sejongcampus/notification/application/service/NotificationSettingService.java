package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.application.dto.request.NotificationSettingRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationSettingResponse;
import com.twinfang.sejongcampus.notification.core.NotificationOption;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationSettingRepository;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class NotificationSettingService {

  private final MemberService memberService;
  private final NotificationSettingRepository notificationSettingRepository;

  @Transactional(readOnly = true)
  public NotificationSettingResponse get(UUID memberId) {
    List<Interest> memberInterests = memberService.getMember(memberId).getInterests();
    NotificationSetting setting = notificationSettingRepository.findById(memberId)
        .orElseGet(() -> new NotificationSetting(memberId));
    return NotificationSettingResponse.of(setting, memberInterests);
  }

  @Transactional(readOnly = true)
  public boolean isOn(UUID memberId, NotificationOption option) {
    NotificationSetting setting = notificationSettingRepository.findById(memberId)
        .orElseGet(() -> new NotificationSetting(memberId));
    return setting.isEnabled() && setting.isOn(option);
  }

  // 보낸 값만 바꾼다
  @Transactional
  public NotificationSettingResponse update(UUID memberId, NotificationSettingRequest request) {
    List<Interest> memberInterests = memberService.getMember(memberId).getInterests();
    notificationSettingRepository.createIfAbsent(memberId);
    NotificationSetting setting = notificationSettingRepository.findForUpdate(memberId);
    if (request.enabled() != null) {
      setting.changeEnabled(request.enabled());
    }
    if (request.options() != null) {
      setting.changeOptions(request.options());
    }
    if (request.interests() != null) {
      setting.changeInterests(apply(setting.interestsOr(memberInterests), request.interests()));
    }
    if (request.keywords() != null) {
      setting.changeKeywords(request.keywords());
    }
    return NotificationSettingResponse.of(setting, memberInterests);
  }

  private List<Interest> apply(List<Interest> current, Map<Interest, Boolean> changes) {
    return Arrays.stream(Interest.values())
        .filter(interest -> changes.getOrDefault(interest, current.contains(interest)))
        .toList();
  }
}
