package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.dto.request.PushTestRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.DeviceDeliveryResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.MemberPushResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.SentNotificationResponse;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.PushDeviceRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

/** 관리자가 한 회원의 기기와 알림을 보고 테스트 푸시를 보낸다 */
@Service
@RequiredArgsConstructor
public class AdminPushService {

  private static final Duration ATTENDANCE = Duration.ofMinutes(15);

  private final MemberRepository memberRepository;
  private final PushDeviceRepository pushDeviceRepository;
  private final NotificationRepository notificationRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSampleService notificationSampleService;
  private final NotificationSender notificationSender;
  private final AdminActionRepository adminActionRepository;

  public MemberPushResponse getMemberPush(UUID memberId) {
    findMember(memberId);
    return new MemberPushResponse(pushDeviceRepository.findByMember(memberId), notificationSettingService.get(memberId),
        notificationSampleService.getSamples(memberId));
  }

  public Page<SentNotificationResponse> getSent(UUID memberId, int page, int size) {
    findMember(memberId);
    return notificationRepository.findSent(memberId, PageRequest.of(page, size));
  }

  /** 도착을 확인하는 것이라 학생이 끈 종류도 보낸다 */
  public List<DeviceDeliveryResponse> sendTest(UUID memberId, PushTestRequest request, String admin) {
    Member member = findMember(memberId);
    String title = request.title().strip();
    String path = request.path() == null ? null
        : request.path().replace(NotificationSampleService.ATTEND_UNTIL, String.valueOf(Instant.now().plus(ATTENDANCE).toEpochMilli()));
    List<DeviceDeliveryResponse> deliveries = notificationSender.sendTest(memberId,
        NotificationMessage.of(request.domain(), NotificationRepository.TEST_KEY + UUID.randomUUID(), title, request.body().strip(), path),
        request.deviceIds());
    adminActionRepository.insert(admin, AdminActionType.PUSH_TEST, member.getStudentId(), title);
    return deliveries;
  }

  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
