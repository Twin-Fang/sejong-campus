package com.twinfang.sejongcampus.app.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.app.application.dto.response.AppStatusResponse;
import com.twinfang.sejongcampus.app.application.dto.response.AppStatusResponse.Maintenance;
import com.twinfang.sejongcampus.app.application.dto.response.AppStatusResponse.Platform;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AppStatusService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final SettingService settingService;

  public AppStatusResponse getStatus() {
    return new AppStatusResponse(
        platform(SettingDefinition.APP_IOS_MIN_VERSION, SettingDefinition.APP_IOS_STORE_URL,
            SettingDefinition.APP_IOS_UPDATE_MESSAGE, findUrl(SettingDefinition.APP_IOS_SCHOOL_APP_URL)),
        platform(SettingDefinition.APP_ANDROID_MIN_VERSION, SettingDefinition.APP_ANDROID_STORE_URL,
            SettingDefinition.APP_ANDROID_UPDATE_MESSAGE, null),
        new Maintenance(Boolean.parseBoolean(settingService.getText(SettingDefinition.APP_MAINTENANCE_ENABLED)),
            settingService.getText(SettingDefinition.APP_MAINTENANCE_MESSAGE), maintenanceEndsAt()));
  }

  private Platform platform(SettingDefinition minVersion, SettingDefinition storeUrl, SettingDefinition message,
      String schoolAppUrl) {
    return new Platform(settingService.getText(minVersion), findUrl(storeUrl),
        settingService.getText(message), schoolAppUrl);
  }

  private String findUrl(SettingDefinition definition) {
    String url = settingService.getText(definition);
    return url.isEmpty() ? null : url;
  }

  private OffsetDateTime maintenanceEndsAt() {
    String endsAt = settingService.getText(SettingDefinition.APP_MAINTENANCE_ENDS_AT);
    return endsAt.isEmpty() ? null
        : LocalDateTime.parse(endsAt, SettingService.DATE_TIME).atZone(SEOUL).toOffsetDateTime();
  }
}
