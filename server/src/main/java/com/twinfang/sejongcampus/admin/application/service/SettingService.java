package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.core.SettingType;
import com.twinfang.sejongcampus.admin.infrastructure.entity.Setting;
import com.twinfang.sejongcampus.admin.infrastructure.repository.SettingRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository;
import java.time.Instant;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class SettingService {

  private final SettingRepository settingRepository;
  private final SettingCipher settingCipher;
  private final NoticeChunkRepository noticeChunkRepository;

  public List<SettingResponse> getSettings() {
    return Arrays.stream(SettingDefinition.values())
        .map(definition -> SettingResponse.of(definition,
            settingRepository.findById(definition.getKey()).orElse(null)))
        .toList();
  }

  // Spring 안에서 쓰는 숫자 설정
  public int getInt(SettingDefinition definition) {
    return Integer.parseInt(currentValue(definition));
  }

  @Transactional
  public SettingResponse update(String key, String input, String username) {
    SettingDefinition definition = SettingDefinition.findByKey(key)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    String value = validate(definition, input.strip());
    // 모델이 다르면 벡터를 비교할 수 없어 지우고 워커가 다시 만들게 한다
    if (definition == SettingDefinition.EMBEDDING_MODEL && !value.equals(currentValue(definition))) {
      noticeChunkRepository.deleteAll();
    }
    String stored = definition.getType() == SettingType.SECRET ? settingCipher.encrypt(key, value) : value;
    return SettingResponse.of(definition, settingRepository.save(new Setting(key, stored, Instant.now(), username)));
  }

  // 워커에 넘길 값. 저장한 것만 담고 SECRET은 복호화한다
  public Map<String, String> getStoredValues() {
    Map<String, String> values = new LinkedHashMap<>();
    settingRepository.findAll().forEach(setting -> SettingDefinition.findByKey(setting.getKey())
        .ifPresent(definition -> {
          if (definition.getType() == SettingType.SECRET) {
            settingCipher.decrypt(setting.getKey(), setting.getValue())
                .ifPresent(plain -> values.put(setting.getKey(), plain));
          } else {
            values.put(setting.getKey(), setting.getValue());
          }
        }));
    return values;
  }

  private String currentValue(SettingDefinition definition) {
    return settingRepository.findById(definition.getKey()).map(Setting::getValue)
        .orElse(definition.getDefaultValue());
  }

  private String validate(SettingDefinition definition, String value) {
    boolean valid = !value.isEmpty() && switch (definition.getType()) {
      case NUMBER -> value.matches("\\d{1,9}")
          && Integer.parseInt(value) >= definition.getMin() && Integer.parseInt(value) <= definition.getMax();
      case BOOLEAN -> value.equals("true") || value.equals("false");
      case SELECT -> definition.getOptions().contains(value);
      case LONG_TEXT -> value.length() <= 10_000;
      case TEXT, SECRET -> value.length() <= 500;
    };
    // 임베딩 키를 함께 보내므로 주소 형식을 확인한다
    if (!valid || definition == SettingDefinition.EMBEDDING_BASE_URL && !value.matches("https?://\\S+")) {
      throw new CustomException(ErrorCode.INVALID_SETTING_VALUE);
    }
    return value;
  }
}
