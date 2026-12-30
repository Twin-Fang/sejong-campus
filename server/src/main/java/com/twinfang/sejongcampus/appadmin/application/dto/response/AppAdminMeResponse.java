package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import java.util.Arrays;
import java.util.List;

/** 앱이 권한이 있는 메뉴만 보이는 데 쓴다. 최고 관리자는 areas에 모든 권한이 있다 */
public record AppAdminMeResponse(boolean owner, List<AdminPermission> permissions) {

  public static AppAdminMeResponse of(CurrentAdmin admin) {
    return new AppAdminMeResponse(admin.owner(), Arrays.stream(AdminPermission.values()).filter(admin::has).toList());
  }
}
