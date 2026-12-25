package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.adminalert.application.dto.request.AlertContactRequest;
import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertContactsResponse;
import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertContactsResponse.ContactResponse;
import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertDeliveryResponse;
import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.adminalert.infrastructure.client.AdminMailer;
import com.twinfang.sejongcampus.adminalert.infrastructure.entity.AlertContact;
import com.twinfang.sejongcampus.adminalert.infrastructure.repository.AlertContactRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.PushDeviceRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 관리자 알림을 받는 사람을 관리한다 */
@Service
@RequiredArgsConstructor
public class AlertContactService {

  private static final AdminAlert TEST = new AdminAlert("시험 알림이에요", "관리자 알림이 잘 도착했어요.", "/admin/alerts");

  private final AlertContactRepository alertContactRepository;
  private final MemberRepository memberRepository;
  private final PushDeviceRepository pushDeviceRepository;
  private final AdminActionRepository adminActionRepository;
  private final AdminMailer adminMailer;
  private final AdminAlertSender adminAlertSender;

  @Transactional(readOnly = true)
  public AlertContactsResponse getContacts() {
    return new AlertContactsResponse(adminMailer.isReady(),
        alertContactRepository.findAllByOrderByCreatedAt().stream().map(this::toResponse).toList());
  }

  @Transactional
  public void create(AlertContactRequest request, String admin) {
    alertContactRepository.save(new AlertContact(request));
    record(admin, request.name().strip());
  }

  @Transactional
  public void update(UUID id, AlertContactRequest request, String admin) {
    find(id).update(request);
    record(admin, request.name().strip());
  }

  @Transactional
  public void delete(UUID id, String admin) {
    AlertContact contact = find(id);
    alertContactRepository.delete(contact);
    record(admin, contact.getName());
  }

  // 메일 서버를 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
  public AlertDeliveryResponse sendTest(UUID id) {
    return adminAlertSender.send(find(id), TEST);
  }

  private AlertContact find(UUID id) {
    return alertContactRepository.findById(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void record(String admin, String name) {
    adminActionRepository.insert(admin, AdminActionType.ALERT_CONTACT_UPDATE, name);
  }

  private ContactResponse toResponse(AlertContact contact) {
    Integer devices = memberRepository.findByStudentIdAndConsentedAtIsNotNull(contact.getStudentId())
        .map(member -> pushDeviceRepository.findByMember(member.getId()).size()).orElse(null);
    return new ContactResponse(contact.getId(), contact.getName(), contact.getEmail(), contact.getStudentId(),
        contact.isMailEnabled(), contact.isPushEnabled(), devices);
  }
}
