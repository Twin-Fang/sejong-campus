package com.twinfang.sejongcampus.auth.application.dto.response;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import java.util.List;

@JsonInclude(JsonInclude.Include.NON_NULL)
public record LoginResponse(String status, String ticket, List<String> items) {

  public static LoginResponse loggedIn() {
    return new LoginResponse("LOGGED_IN", null, null);
  }

  public static LoginResponse consentRequired(String ticket) {
    return new LoginResponse("CONSENT_REQUIRED", ticket, PortalProfile.CONSENT_ITEMS);
  }
}
