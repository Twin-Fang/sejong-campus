package com.twinfang.sejongcampus.payment.core;

import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum CreditProduct {
  SMALL("작은 팩", SettingDefinition.CHARGE_SMALL_PRICE, SettingDefinition.CHARGE_SMALL_CREDIT),
  MEDIUM("중간 팩", SettingDefinition.CHARGE_MEDIUM_PRICE, SettingDefinition.CHARGE_MEDIUM_CREDIT),
  LARGE("큰 팩", SettingDefinition.CHARGE_LARGE_PRICE, SettingDefinition.CHARGE_LARGE_CREDIT);

  private final String label;
  private final SettingDefinition price;
  private final SettingDefinition credit;
}
