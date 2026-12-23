package com.twinfang.sejongcampus.notification.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.core.NotificationOption;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.util.Arrays;
import java.util.List;

// enabled가 꺼져 있으면 아무 알림도 보내지 않지만, 종류별 설정은 그대로 내려준다
public record NotificationSettingResponse(boolean enabled, List<OptionResponse> options,
    List<InterestResponse> interests, List<String> keywords) {

  public record OptionResponse(NotificationOption code, String group, String label, boolean enabled) {
  }

  public record InterestResponse(Interest code, String label, boolean enabled) {
  }

  public static NotificationSettingResponse of(NotificationSetting setting, List<Interest> memberInterests) {
    List<Interest> interests = setting.interestsOr(memberInterests);
    return new NotificationSettingResponse(setting.isEnabled(),
        Arrays.stream(NotificationOption.values())
            .map(option -> new OptionResponse(option, option.getGroup(), option.getLabel(), setting.isOn(option)))
            .toList(),
        Arrays.stream(Interest.values())
            .map(interest -> new InterestResponse(interest, interest.getLabel(), interests.contains(interest)))
            .toList(),
        setting.getKeywords());
  }
}
