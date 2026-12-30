package com.twinfang.sejongcampus.admin.infrastructure.config;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/** 관리자 API를 쓸 수 있는 권한. 하나라도 있으면 되고, 비우면 모든 관리자가 쓴다. 붙이지 않은 API는 최고 관리자만 쓴다 */
@Target({ElementType.TYPE, ElementType.METHOD})
@Retention(RetentionPolicy.RUNTIME)
public @interface AdminAccess {

  AdminPermission[] value() default {};
}
