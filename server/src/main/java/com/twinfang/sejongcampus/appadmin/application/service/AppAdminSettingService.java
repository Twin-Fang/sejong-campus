package com.twinfang.sejongcampus.appadmin.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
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

  /** 최고 관리자가 아니면 권한마다 정해진 설정만 다룬다. API 키와 가격은 줄 수 있는 권한이 없다 */
  public static boolean canChange(CurrentAdmin admin, String key) {
    return admin.canDoEverything() || SettingDefinition.findByKey(key).map(AppAdminSettingService::permissionOf).filter(admin::has).isPresent();
  }

  private static AdminPermission permissionOf(SettingDefinition definition) {
    return switch (definition) {
      case APP_IOS_MIN_VERSION, APP_IOS_UPDATE_MESSAGE, APP_ANDROID_MIN_VERSION, APP_ANDROID_UPDATE_MESSAGE -> AdminPermission.APP_VERSION;
      case APP_MAINTENANCE_ENABLED, APP_MAINTENANCE_MESSAGE, APP_MAINTENANCE_ENDS_AT -> AdminPermission.APP_MAINTENANCE;
      case CHAT_DAILY_ANSWERS -> AdminPermission.DAILY_ANSWERS;
      case SHOP_REQUIRED_VOTES -> AdminPermission.SHOP;
      default -> null;
    };
  }

  public AppSettingsResponse getSettings() {
    return new AppSettingsResponse(settingService.getSettings(ALLOWED), searchService.countAnswersToday());
  }

  @Transactional
  public AppSettingsResponse update(Map<String, String> values, CurrentAdmin admin, String adminName) {
    if (!values.keySet().stream().allMatch(key -> SettingDefinition.findByKey(key).filter(ALLOWED::contains).isPresent())) {
      throw new CustomException(ErrorCode.APP_ADMIN_WEB_ONLY);
    }
    if (!values.keySet().stream().allMatch(key -> canChange(admin, key))) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
    values.forEach((key, value) -> settingService.update(key, value, adminName));
    return getSettings();
  }
}
