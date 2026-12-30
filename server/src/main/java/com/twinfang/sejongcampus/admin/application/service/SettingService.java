package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.SettingHistoryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.core.SettingType;
import com.twinfang.sejongcampus.admin.infrastructure.client.ModelClient;
import com.twinfang.sejongcampus.admin.infrastructure.entity.Setting;
import com.twinfang.sejongcampus.admin.infrastructure.entity.SettingHistory;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.admin.infrastructure.repository.SettingHistoryRepository;
import com.twinfang.sejongcampus.admin.infrastructure.repository.SettingRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.infrastructure.repository.PostEmbeddingRepository;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository;
import com.twinfang.sejongcampus.schoolpage.infrastructure.repository.SchoolPageRepository;
import com.twinfang.sejongcampus.search.application.service.QueryEmbedder;
import com.twinfang.sejongcampus.search.infrastructure.repository.NoticeChunkRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.time.format.ResolverStyle;
import java.util.EnumSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.function.ToIntFunction;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class SettingService {

  // STRICT라야 2월 30일 같은 날짜를 막는다
  public static final DateTimeFormatter DATE_TIME =
      DateTimeFormatter.ofPattern("uuuu-MM-dd HH:mm").withResolverStyle(ResolverStyle.STRICT);

  private static final DateTimeFormatter DATE = DateTimeFormatter.ISO_LOCAL_DATE;
  private static final Set<SettingDefinition> EXAM_AMOUNTS = EnumSet.of(SettingDefinition.CREDIT_EXAM_PRICE,
      SettingDefinition.CREDIT_EXAM_SELLER_AMOUNT, SettingDefinition.CREDIT_EXAM_LIKE_AMOUNT);

  private final SettingRepository settingRepository;
  private final SettingHistoryRepository settingHistoryRepository;
  private final SettingCipher settingCipher;
  private final ModelClient modelClient;
  private final NoticeChunkRepository noticeChunkRepository;
  private final ProfessorRepository professorRepository;
  private final SchoolPageRepository schoolPageRepository;
  private final PostEmbeddingRepository postEmbeddingRepository;
  private final QueryEmbedder queryEmbedder;
  private final AdminActionRepository adminActionRepository;
  private final ApplicationEventPublisher eventPublisher;

  public List<SettingResponse> getSettings() {
    return getSettings(List.of(SettingDefinition.values()));
  }

  public List<SettingResponse> getSettings(List<SettingDefinition> definitions) {
    return definitions.stream()
        .map(definition -> toResponse(definition, settingRepository.findById(definition.getKey()).orElse(null)))
        .toList();
  }

  // Spring 안에서 쓰는 글 설정
  public String getText(SettingDefinition definition) {
    return currentValue(definition);
  }

  // Spring 안에서 쓰는 날짜 설정. 정하지 않았으면 비어 있다
  public Optional<LocalDate> getDate(SettingDefinition definition) {
    return Optional.of(currentValue(definition)).filter(value -> !value.isEmpty()).map(value -> LocalDate.parse(value, DATE));
  }

  // Spring 안에서 쓰는 비밀 값. 등록하지 않았거나 읽지 못하면 비어 있다
  public Optional<String> getSecret(SettingDefinition definition) {
    return settingRepository.findById(definition.getKey())
        .flatMap(setting -> settingCipher.decrypt(setting.getKey(), setting.getValue()));
  }

  // Spring 안에서 쓰는 숫자 설정
  public int getInt(SettingDefinition definition) {
    return Integer.parseInt(currentValue(definition));
  }

  // 지금 지침과 비교할 새 지침. 비교하지 않는 설정이면 비어 있다
  public Optional<String> findCandidatePrompt(String currentPrompt) {
    return Optional.of(getText(SettingDefinition.CHAT_CANDIDATE_PROMPT))
        .filter(prompt -> !prompt.isEmpty() && !prompt.equals(currentPrompt))
        .filter(prompt -> getInt(SettingDefinition.CHAT_COMPARE_PERCENT) > 0);
  }

  @Transactional
  public SettingResponse update(String key, String input, String changedBy) {
    SettingDefinition definition = find(key);
    String value = validate(definition, input.strip());
    String stored = definition.getType() == SettingType.SECRET ? settingCipher.encrypt(key, value) : value;
    adminActionRepository.insert(changedBy, AdminActionType.SETTING_UPDATE, definition.getLabel());
    return save(definition, stored, changedBy);
  }

  public List<SettingHistoryResponse> getHistory(String key) {
    boolean secret = find(key).getType() == SettingType.SECRET;
    return settingHistoryRepository.findBySettingKeyOrderByIdDesc(key).stream()
        .map(history -> SettingHistoryResponse.of(history, secret))
        .toList();
  }

  // 이력을 지우지 않고 고른 값을 새 값으로 다시 저장한다. SECRET은 암호문 그대로 옮긴다
  @Transactional
  public SettingResponse rollback(String key, String historyId, String changedBy) {
    SettingDefinition definition = find(key);
    SettingHistory target = settingHistoryRepository.findBySettingKeyOrderByIdDesc(key).stream()
        .filter(history -> String.valueOf(history.getId()).equals(historyId))
        .findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    adminActionRepository.insert(changedBy, AdminActionType.SETTING_ROLLBACK, definition.getLabel());
    return save(definition, target.getValue(), changedBy);
  }

  // 워커에 넘길 값. 저장한 것만 담고 SECRET은 복호화한다. 앱 설정은 워커가 쓰지 않고 심사용 비밀번호가 있어 뺀다
  public Map<String, String> getStoredValues() {
    Map<String, String> values = new LinkedHashMap<>();
    settingRepository.findAll().forEach(setting -> SettingDefinition.findByKey(setting.getKey())
        // 워커가 쓰지 않는 결제 키와 카카오 키는 넘기지 않는다
        .filter(definition -> definition != SettingDefinition.CHARGE_SECRET_KEY && definition != SettingDefinition.SHOP_KAKAO_API_KEY)
        .filter(definition -> !definition.getKey().startsWith("app.") && !definition.getKey().startsWith("mail."))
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

  // stored가 null이면 등록하지 않은 처음 상태로 돌린다
  private SettingResponse save(SettingDefinition definition, String stored, String changedBy) {
    requireChargeKeys(definition, stored);
    requireExamPrice(definition, stored);
    String key = definition.getKey();
    Setting current = settingRepository.findById(key).orElse(null);
    // 처음 바꿀 때는 그전 값도 남겨 처음 상태로 돌아갈 수 있게 한다
    if (!settingHistoryRepository.existsBySettingKey(key)) {
      settingHistoryRepository.save(new SettingHistory(key, definition.getDefaultValue(), null, null));
      if (current != null) {
        settingHistoryRepository.save(
            new SettingHistory(key, current.getValue(), current.getUpdatedAt(), current.getUpdatedBy()));
      }
    }
    // 모델이 다르면 벡터를 비교할 수 없어 지우고 다시 만들게 한다
    if (definition == SettingDefinition.EMBEDDING_MODEL && !stored.equals(currentValue(definition))) {
      noticeChunkRepository.deleteAll();
      professorRepository.deleteAll();
      schoolPageRepository.deleteAll();
      postEmbeddingRepository.deleteAll();
      queryEmbedder.clear();
    }
    Instant now = Instant.now();
    settingHistoryRepository.save(new SettingHistory(key, stored, now, changedBy));
    Setting saved = null;
    if (stored == null) {
      settingRepository.deleteById(key);
    } else {
      saved = settingRepository.save(new Setting(key, stored, now, changedBy));
    }
    eventPublisher.publishEvent(new SettingChanged(definition));
    return toResponse(definition, saved);
  }

  // 키가 없으면 켜도 학생에게는 꺼진 그대로라, 켤 때와 켠 채로 키를 지울 때 막는다
  private void requireChargeKeys(SettingDefinition definition, String stored) {
    if (definition == SettingDefinition.CHARGE_ENABLED && Boolean.parseBoolean(stored)
        && (getText(SettingDefinition.CHARGE_CLIENT_KEY).isEmpty() || getSecret(SettingDefinition.CHARGE_SECRET_KEY).isEmpty())) {
      throw new CustomException(ErrorCode.INVALID_SETTING_VALUE, "토스페이먼츠 키 두 개를 먼저 저장하면 충전을 켤 수 있어요.");
    }
    boolean isKey = definition == SettingDefinition.CHARGE_CLIENT_KEY || definition == SettingDefinition.CHARGE_SECRET_KEY;
    if (isKey && (stored == null || stored.isEmpty()) && Boolean.parseBoolean(getText(SettingDefinition.CHARGE_ENABLED))) {
      throw new CustomException(ErrorCode.INVALID_SETTING_VALUE, "충전을 먼저 끄면 키를 지울 수 있어요.");
    }
  }

  // 판매자가 가격보다 많이 받으면 서로 사 주고 좋아요를 눌러 크레딧을 불릴 수 있다
  private void requireExamPrice(SettingDefinition definition, String stored) {
    if (!EXAM_AMOUNTS.contains(definition)) {
      return;
    }
    ToIntFunction<SettingDefinition> amount = it ->
        it != definition ? getInt(it) : Integer.parseInt(stored == null ? it.getDefaultValue() : stored);
    int price = amount.applyAsInt(SettingDefinition.CREDIT_EXAM_PRICE);
    int sale = amount.applyAsInt(SettingDefinition.CREDIT_EXAM_SELLER_AMOUNT);
    int like = amount.applyAsInt(SettingDefinition.CREDIT_EXAM_LIKE_AMOUNT);
    if (sale + like > price) {
      throw new CustomException(ErrorCode.INVALID_SETTING_VALUE,
          "판매자 적립(%,d)과 좋아요 보상(%,d)을 더하면 족보 가격(%,d)보다 커요. %s".formatted(sale, like, price,
              definition == SettingDefinition.CREDIT_EXAM_PRICE ? "두 보상을 먼저 낮춰 주세요." : "가격을 먼저 올려 주세요."));
    }
  }

  private SettingResponse toResponse(SettingDefinition definition, Setting stored) {
    return SettingResponse.of(definition, stored, options(definition));
  }

  // DLP 모델의 선택지는 AI 서버의 목록이다. 목록을 읽지 못해도 지금 값은 들어 있어야 한다
  private List<String> options(SettingDefinition definition) {
    if (definition != SettingDefinition.DLP_MODEL) {
      return definition.getOptions();
    }
    List<String> models = modelClient.getModels();
    String current = currentValue(definition);
    return models.contains(current) ? models : Stream.concat(Stream.of(current), models.stream()).toList();
  }

  private SettingDefinition find(String key) {
    return SettingDefinition.findByKey(key)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private String currentValue(SettingDefinition definition) {
    return settingRepository.findById(definition.getKey()).map(Setting::getValue)
        .orElse(definition.getDefaultValue());
  }

  private String validate(SettingDefinition definition, String value) {
    // 처음 값이 빈 설정은 다시 비울 수 있다
    if (value.isEmpty() && "".equals(definition.getDefaultValue())) {
      return value;
    }
    boolean valid = !value.isEmpty() && switch (definition.getType()) {
      case NUMBER -> value.matches("\\d{1,9}")
          && Integer.parseInt(value) >= definition.getMin() && Integer.parseInt(value) <= definition.getMax();
      case BOOLEAN -> value.equals("true") || value.equals("false");
      case SELECT -> options(definition).contains(value);
      case LONG_TEXT -> value.length() <= 10_000;
      case TEXT, SECRET -> value.length() <= 500;
    };
    if (!valid || !matchesFormat(definition, value)) {
      throw new CustomException(ErrorCode.INVALID_SETTING_VALUE);
    }
    return value;
  }

  private boolean isDateTime(String value) {
    try {
      LocalDateTime.parse(value, DATE_TIME);
      return true;
    } catch (DateTimeParseException e) {
      return false;
    }
  }

  private boolean isDate(String value) {
    try {
      LocalDate.parse(value, DATE);
      return true;
    } catch (DateTimeParseException e) {
      return false;
    }
  }

  private boolean matchesFormat(SettingDefinition definition, String value) {
    return switch (definition) {
      // 임베딩 키를 함께 보내므로 주소 형식을 확인한다
      case EMBEDDING_BASE_URL -> value.matches("https?://\\S+");
      case APP_IOS_STORE_URL, APP_ANDROID_STORE_URL -> value.matches("https://\\S+");
      case APP_IOS_SCHOOL_APP_URL -> value.matches("[a-zA-Z][a-zA-Z0-9+.-]*:\\S*");
      case APP_IOS_MIN_VERSION, APP_ANDROID_MIN_VERSION -> value.matches("\\d{1,4}\\.\\d{1,4}\\.\\d{1,4}");
      case APP_MAINTENANCE_ENDS_AT -> isDateTime(value);
      case TERM_FIRST_START, TERM_SECOND_START -> isDate(value);
      case MAIL_SENDER -> value.matches("[^\\s@]+@[^\\s@]+\\.[^\\s@]+");
      case MAIL_APP_PASSWORD -> value.replace(" ", "").matches("[a-zA-Z]{16}");
      case CHARGE_CLIENT_KEY -> value.matches("(test|live)_ck_\\w+");
      case SHOP_KAKAO_API_KEY -> value.matches("\\w+");
      case CHARGE_SECRET_KEY -> value.matches("(test|live)_sk_\\w+");
      case APP_REVIEW_STUDENT_ID -> value.matches("\\d{8}");
      case APP_REVIEW_PASSWORD -> value.length() >= 8;
      default -> true;
    };
  }
}
