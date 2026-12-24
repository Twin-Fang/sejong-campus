package com.twinfang.sejongcampus.notification.application.dto.response;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalTime;
import java.util.Arrays;
import java.util.List;

/**
 * enabled나 도메인이 꺼져 있어도 종류별로 고른 값은 그대로 내려준다.
 * options와 interests는 이전 앱이 쓰는 모양이다. 이전 앱이 사라지면 지운다
 */
public record NotificationSettingResponse(boolean enabled, List<DomainResponse> domains, QuietResponse quiet,
    List<OptionResponse> options, List<InterestResponse> interests, List<String> keywords) {

  public record DomainResponse(NotificationDomain code, String label, boolean enabled, List<KindResponse> kinds) {
  }

  public record KindResponse(NotificationKind code, String label, boolean enabled) {
  }

  public record QuietResponse(boolean enabled, @JsonFormat(pattern = "HH:mm") LocalTime start, @JsonFormat(pattern = "HH:mm") LocalTime end) {
  }

  public record OptionResponse(NotificationKind code, String group, String label, boolean enabled) {
  }

  public record InterestResponse(Interest code, String label, boolean enabled) {
  }

  public static NotificationSettingResponse of(NotificationSetting setting, List<Interest> memberInterests) {
    List<Interest> interests = setting.interestsOr(memberInterests);
    return new NotificationSettingResponse(setting.isEnabled(),
        Arrays.stream(NotificationDomain.values())
            .map(domain -> new DomainResponse(domain, domain.getLabel(), setting.isSelected(domain), kindsOf(domain, setting, interests)))
            .toList(),
        new QuietResponse(setting.isQuietEnabled(), setting.getQuietStart(), setting.getQuietEnd()),
        Arrays.stream(NotificationKind.values()).filter(kind -> kind.getInterest() == null)
            .map(kind -> new OptionResponse(kind, kind.getDomain().getLabel(), kind.getLabel(), setting.isSelected(kind)))
            .toList(),
        Arrays.stream(Interest.values())
            .map(interest -> new InterestResponse(interest, interest.getLabel(), interests.contains(interest)))
            .toList(),
        setting.getKeywords());
  }

  private static List<KindResponse> kindsOf(NotificationDomain domain, NotificationSetting setting, List<Interest> interests) {
    return Arrays.stream(NotificationKind.values()).filter(kind -> kind.getDomain() == domain)
        .map(kind -> new KindResponse(kind, kind.getLabel(),
            kind.getInterest() == null ? setting.isSelected(kind) : interests.contains(kind.getInterest())))
        .toList();
  }
}
