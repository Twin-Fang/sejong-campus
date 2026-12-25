package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 스토어 심사자는 학교 포털 계정이 없어, 관리자가 정한 계정 하나만 포털을 거치지 않고 로그인한다. 정하지 않으면 꺼져 있다
@Component
@RequiredArgsConstructor
public class ReviewAccount {

  private final SettingService settingService;

  public boolean matches(String studentId) {
    String configured = settingService.getText(SettingDefinition.APP_REVIEW_STUDENT_ID);
    return !configured.isEmpty() && configured.equals(studentId);
  }

  // 심사용 계정으로 넣은 값이 진짜 학교로 가지 않게, 학교에 요청하기 전에 부른다
  public void requireSchoolAccount(String studentId) {
    if (matches(studentId)) {
      throw new CustomException(ErrorCode.REVIEW_ACCOUNT);
    }
  }

  // 실제 학생의 정보를 넣지 않는다
  public PortalProfile authenticate(String studentId, String password) {
    boolean matched = settingService.getSecret(SettingDefinition.APP_REVIEW_PASSWORD)
        .filter(expected -> MessageDigest.isEqual(
            password.getBytes(StandardCharsets.UTF_8), expected.getBytes(StandardCharsets.UTF_8)))
        .isPresent();
    if (!matched) {
      throw new CustomException(ErrorCode.WRONG_CREDENTIALS);
    }
    return new PortalProfile(studentId, "심사용 계정", "컴퓨터공학과", "3", "재학");
  }
}
