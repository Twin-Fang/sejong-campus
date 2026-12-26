package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingCipher;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.promotion.application.dto.request.ReceiverRequest;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

/** 기프티콘 번호와 받을 곳을 암호화한다. 관리자 설정과 같은 AES-256-GCM을 쓰고, 줄의 id를 묶어 다른 줄로 옮겨 쓰지 못하게 한다 */
@Component
@RequiredArgsConstructor
class PrizeSecrets {

  private final SettingCipher cipher;
  private final JsonMapper jsonMapper;

  String encryptCode(UUID gifticonId, String code) {
    return cipher.encrypt("gifticon:" + gifticonId, code);
  }

  String decryptCode(UUID gifticonId, String encrypted) {
    return decrypt("gifticon:" + gifticonId, encrypted);
  }

  String encryptReceiver(UUID winnerId, ReceiverRequest receiver) {
    return cipher.encrypt("receiver:" + winnerId, jsonMapper.writeValueAsString(receiver));
  }

  ReceiverRequest decryptReceiver(UUID winnerId, String encrypted) {
    return jsonMapper.readValue(decrypt("receiver:" + winnerId, encrypted), ReceiverRequest.class);
  }

  private String decrypt(String name, String encrypted) {
    return cipher.decrypt(name, encrypted).orElseThrow(() -> new CustomException(ErrorCode.PROMOTION_SECRET_UNREADABLE));
  }
}
