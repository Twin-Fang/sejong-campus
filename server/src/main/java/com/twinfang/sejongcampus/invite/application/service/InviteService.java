package com.twinfang.sejongcampus.invite.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.auth.application.service.ReviewAccount;
import com.twinfang.sejongcampus.club.application.service.ClubCodes;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.invite.application.dto.response.AdminInviteResponse;
import com.twinfang.sejongcampus.invite.application.dto.response.InviteCheckResponse;
import com.twinfang.sejongcampus.invite.application.dto.response.InviteResponse;
import com.twinfang.sejongcampus.invite.infrastructure.repository.InviteRepository;
import com.twinfang.sejongcampus.invite.infrastructure.repository.InviteRepository.Inviter;
import com.twinfang.sejongcampus.invite.infrastructure.repository.InviteRepository.Total;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.web.PagedModel;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class InviteService {

  private static final int PAGE_SIZE = 20;

  private final InviteRepository inviteRepository;
  private final CreditService creditService;
  private final SettingService settingService;
  private final SuspensionRepository suspensionRepository;
  private final ReviewAccount reviewAccount;
  private final AdminActionRepository adminActionRepository;
  private final ApplicationEventPublisher eventPublisher;

  /** 코드는 처음 볼 때 만든다 */
  @Transactional
  public InviteResponse getInvite(UUID memberId) {
    Optional<String> code = inviteRepository.findCode(memberId);
    while (code.isEmpty()) {
      inviteRepository.createCode(memberId, ClubCodes.create());
      code = inviteRepository.findCode(memberId);
    }
    Total total = inviteRepository.sumByInviter(memberId);
    return new InviteResponse(code.get(), "/invite?code=" + code.get(), total.friends(), total.received(),
        settingService.getInt(SettingDefinition.CREDIT_INVITER_AMOUNT), settingService.getInt(SettingDefinition.CREDIT_INVITEE_AMOUNT));
  }

  @Transactional(readOnly = true)
  public InviteCheckResponse check(String code) {
    return new InviteCheckResponse(isValid(code), settingService.getInt(SettingDefinition.CREDIT_INVITEE_AMOUNT));
  }

  /** 가입한 학생의 지갑을 연다. 초대받아 처음 가입했으면 두 학생에게 보상도 준다. 코드가 없거나 틀려도 지갑은 연다 */
  @Transactional
  public void openWallet(Member invitee, String code) {
    // 지갑을 열면 가입한 기록이 남으므로 먼저 확인한다
    boolean rewardable = code != null && isValid(code) && !creditService.hasJoined(invitee)
        && !reviewAccount.matches(invitee.getStudentId());
    Optional<Inviter> inviter = rewardable ? inviteRepository.lockInviter(ClubCodes.normalize(code)) : Optional.empty();
    if (!rewardable || inviter.filter(found -> reviewAccount.matches(found.studentId())).isPresent()) {
      creditService.openWallet(invitee.getId());
      return;
    }
    UUID inviterId = inviter.map(Inviter::id).orElse(null);
    int inviterAmount = inviter.filter(found -> !suspensionRepository.isServiceSuspended(found.studentId())).isPresent()
        ? settingService.getInt(SettingDefinition.CREDIT_INVITER_AMOUNT) : 0;
    int inviteeAmount = settingService.getInt(SettingDefinition.CREDIT_INVITEE_AMOUNT);
    creditService.earnInvite(inviterId, inviterAmount, invitee.getId(), inviteeAmount, () -> {
      boolean recorded = inviteRepository.record(inviterId, inviterAmount, invitee.getId(), inviteeAmount);
      if (recorded && inviterAmount > 0) {
        notifyInviter(inviterId, inviterAmount, invitee.getId());
      }
      return recorded;
    });
  }

  // 친구가 누구인지는 알리지 않는다
  private void notifyInviter(UUID inviterId, int amount, UUID inviteeId) {
    eventPublisher.publishEvent(new NotificationRequested(inviterId, NotificationKind.INVITE_JOINED, "INVITE_JOINED:" + inviteeId,
        "초대한 친구가 가입했어요", "%,d크레딧을 받았어요.".formatted(amount), "/me/invite"));
  }

  @Transactional(readOnly = true)
  public PagedModel<AdminInviteResponse> search(String query, int page) {
    return new PagedModel<>(inviteRepository.search(query, PageRequest.of(page, PAGE_SIZE)));
  }

  /** 두 학생에게 준 크레딧을 남은 만큼만 회수한다. 한 번만 할 수 있다 */
  @Transactional
  public void takeBack(UUID id, String reason, String handledBy) {
    AdminInviteResponse invite = inviteRepository.findForUpdate(id)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (invite.takenAt() != null) {
      throw new CustomException(ErrorCode.INVITE_ALREADY_TAKEN);
    }
    CreditService.InviteTaken taken = creditService.takeInvite(
        invite.inviterId(), invite.inviterAmount(), invite.inviteeId(), invite.inviteeAmount(), reason, handledBy);
    inviteRepository.markTaken(id, taken.inviter(), taken.invitee(), reason);
    String studentId = invite.inviterStudentId() != null ? invite.inviterStudentId() : invite.inviteeStudentId();
    adminActionRepository.insert(handledBy, AdminActionType.INVITE_TAKE_BACK, studentId == null ? "" : studentId,
        "초대한 학생 %d 크레딧, 초대받은 학생 %d 크레딧 · %s".formatted(taken.inviter(), taken.invitee(), reason));
  }

  private boolean isValid(String code) {
    // 우리가 만들지 않은 모양이면 찾지 않는다. 가입은 코드가 무엇이든 되어야 한다
    return ClubCodes.normalize(code).matches("[2-9A-Z]{8}") && inviteRepository.existsCode(ClubCodes.normalize(code));
  }
}
