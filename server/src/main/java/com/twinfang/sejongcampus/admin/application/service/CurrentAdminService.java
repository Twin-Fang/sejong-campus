package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import java.security.Principal;
import java.util.EnumSet;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 로그인한 관리자가 지금도 관리자인지와 그 권한을 찾는다 */
@Service
@RequiredArgsConstructor
public class CurrentAdminService {

  private final AdminAuthService adminAuthService;
  private final AppAdminRepository appAdminRepository;
  private final SuspensionRepository suspensionRepository;

  public CurrentAdmin get(Principal principal) {
    return Optional.ofNullable(principal).map(Principal::getName).flatMap(this::find)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
  }

  private Optional<CurrentAdmin> find(String subject) {
    if (adminAuthService.isEmergency(subject)) {
      return Optional.of(new CurrentAdmin(adminAuthService.displayName(subject), false, true, EnumSet.allOf(AdminPermission.class)));
    }
    return AdminAuthService.memberId(subject)
        .filter(suspensionRepository::canUseService)
        .flatMap(appAdminRepository::findAdmin);
  }
}
