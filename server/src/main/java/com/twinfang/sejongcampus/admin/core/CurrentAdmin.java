package com.twinfang.sejongcampus.admin.core;

import java.util.Set;

/** 요청한 관리자. emergency는 서버 설정에 적힌 비상용 계정이고, 최고 관리자를 정할 수 있다 */
public record CurrentAdmin(String name, boolean owner, boolean emergency, Set<AdminPermission> permissions) {

  /** 이 값이 담긴 요청의 속성 */
  public static final String ATTRIBUTE = "currentAdmin";

  public boolean canDoEverything() {
    return owner || emergency;
  }

  public boolean has(AdminPermission permission) {
    return canDoEverything() || permissions.contains(permission);
  }
}
