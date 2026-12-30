package com.twinfang.sejongcampus.appadmin.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppSettingsResponse;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.search.application.service.SearchService;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 앱에서 바꿀 수 있는 급한 설정. 여기 적지 않은 설정은 읽는 것도 막는다 */
@Service
@RequiredArgsConstructor
public class AppAdminSettingService {

  private static final List<SettingDefinition> ALLOWED = List.of(
      SettingDefinition.APP_IOS_MIN_VERSION, SettingDefinition.APP_IOS_UPDATE_MESSAGE,
      SettingDefinition.APP_ANDROID_MIN_VERSION, SettingDefinition.APP_ANDROID_UPDATE_MESSAGE,
      SettingDefinition.APP_MAINTENANCE_ENABLED, SettingDefinition.APP_MAINTENANCE_MESSAGE, SettingDefinition.APP_MAINTENANCE_ENDS_AT,
      SettingDefinition.CHAT_DAILY_ANSWERS);

  private final SettingService settingService;
  private final SearchService searchService;

  /** 앱 운영 권한으로 바꿀 수 있는 설정인지 본다 */
  public static boolean isAllowed(String key) {
    return SettingDefinition.findByKey(key).filter(ALLOWED::contains).isPresent();
  }

  public AppSettingsResponse getSettings() {
    return new AppSettingsResponse(settingService.getSettings(ALLOWED), searchService.countAnswersToday());
  }

  @Transactional
  public AppSettingsResponse update(Map<String, String> values, String adminName) {
    if (!values.keySet().stream().allMatch(AppAdminSettingService::isAllowed)) {
      throw new CustomException(ErrorCode.APP_ADMIN_WEB_ONLY);
    }
    values.forEach((key, value) -> settingService.update(key, value, adminName));
    return getSettings();
  }
}
