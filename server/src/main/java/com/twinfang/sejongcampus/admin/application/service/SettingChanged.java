package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.core.SettingDefinition;

/** 관리자가 설정을 바꿨을 때 같은 트랜잭션 안에서 내는 이벤트 */
public record SettingChanged(SettingDefinition definition) {
}
