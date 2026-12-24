package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.application.dto.request.NotificationSettingRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationSettingResponse;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationSettingRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.PushDeviceRepository;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class NotificationSettingService {

  private final MemberService memberService;
  private final NotificationSettingRepository notificationSettingRepository;
  private final PushDeviceRepository pushDeviceRepository;

  @Transactional(readOnly = true)
  public NotificationSettingResponse get(UUID memberId) {
    return NotificationSettingResponse.of(find(memberId), memberService.getMember(memberId).getInterests());
  }

  @Transactional(readOnly = true)
  public boolean isOn(UUID memberId, NotificationKind kind) {
    return find(memberId).isOn(kind);
  }

  /** 회원마다의 설정. 바꾼 적이 없으면 처음 값이다 */
  @Transactional(readOnly = true)
  public Map<UUID, NotificationSetting> findAll(Collection<UUID> memberIds) {
    Map<UUID, NotificationSetting> stored = notificationSettingRepository.findAllById(memberIds).stream()
        .collect(Collectors.toMap(NotificationSetting::getMemberId, Function.identity()));
    return memberIds.stream().distinct()
        .collect(Collectors.toMap(Function.identity(), id -> stored.getOrDefault(id, new NotificationSetting(id))));
  }

  /** 앱에 기기를 등록했고 전체 알림을 끄지 않은 학생의 설정 */
  @Transactional(readOnly = true)
  public Map<UUID, NotificationSetting> findReachable() {
    return findAll(pushDeviceRepository.findReachableMembers());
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
    if (request.domains() != null) {
      setting.changeDomains(request.domains());
    }
    if (request.quiet() != null) {
      setting.changeQuiet(request.quiet().enabled(), request.quiet().start(), request.quiet().end());
    }
    if (request.options() != null) {
      setting.changeKinds(request.options());
    }
    if (request.interests() != null) {
      changeInterests(setting, memberInterests, request.interests());
    }
    if (request.kinds() != null) {
      changeKinds(setting, memberInterests, request.kinds());
    }
    if (request.keywords() != null) {
      setting.changeKeywords(request.keywords());
    }
    return NotificationSettingResponse.of(setting, memberInterests);
  }

  // 관심 분야로 켜는 종류는 관심 분야를 바꾼다
  private void changeKinds(NotificationSetting setting, List<Interest> memberInterests, Map<NotificationKind, Boolean> changes) {
    Map<Interest, Boolean> interests = new HashMap<>();
    Map<NotificationKind, Boolean> kinds = new HashMap<>();
    changes.forEach((kind, on) -> {
      if (kind.getInterest() == null) {
        kinds.put(kind, on);
      } else {
        interests.put(kind.getInterest(), on);
      }
    });
    setting.changeKinds(kinds);
    if (!interests.isEmpty()) {
      changeInterests(setting, memberInterests, interests);
    }
  }

  private void changeInterests(NotificationSetting setting, List<Interest> memberInterests, Map<Interest, Boolean> changes) {
    List<Interest> current = setting.interestsOr(memberInterests);
    setting.changeInterests(Arrays.stream(Interest.values())
        .filter(interest -> changes.getOrDefault(interest, current.contains(interest)))
        .toList());
  }

  private NotificationSetting find(UUID memberId) {
    return notificationSettingRepository.findById(memberId).orElseGet(() -> new NotificationSetting(memberId));
  }
}
