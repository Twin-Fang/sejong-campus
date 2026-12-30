package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import java.util.Arrays;
import java.util.List;

/** owner면 모든 일을 할 수 있다. emergency는 비상용 계정이라 최고 관리자도 정할 수 있다 */
public record AdminResponse(String username, boolean owner, boolean emergency, List<AdminPermission> permissions) {

  public static AdminResponse of(CurrentAdmin admin) {
    return new AdminResponse(admin.name(), admin.canDoEverything(), admin.emergency(),
        Arrays.stream(AdminPermission.values()).filter(admin::has).toList());
  }
}
