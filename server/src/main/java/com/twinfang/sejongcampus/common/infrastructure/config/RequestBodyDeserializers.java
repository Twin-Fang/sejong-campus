package com.twinfang.sejongcampus.common.infrastructure.config;

import java.time.LocalDate;
import org.springframework.boot.jackson.JacksonComponent;
import tools.jackson.core.JsonParser;
import tools.jackson.databind.DeserializationContext;
import tools.jackson.databind.ValueDeserializer;
import tools.jackson.databind.deser.jdk.StringDeserializer;
import tools.jackson.databind.ext.javatime.deser.LocalDateDeserializer;

// PostgreSQL이 저장하지 못하는 값을 본문을 읽을 때 400으로 거절한다. 두지 않으면 저장할 때 500이 된다
@JacksonComponent
public class RequestBodyDeserializers {

  private static final int MAX_YEAR = 9999;

  public static class StorableString extends ValueDeserializer<String> {

    @Override
    public String deserialize(JsonParser parser, DeserializationContext context) {
      String value = StringDeserializer.instance.deserialize(parser, context);
      if (value != null && value.indexOf('\0') >= 0) {
        return context.reportInputMismatch(String.class, "NUL 문자가 있습니다");
      }
      return value;
    }
  }

  public static class StorableDate extends ValueDeserializer<LocalDate> {

    @Override
    public LocalDate deserialize(JsonParser parser, DeserializationContext context) {
      LocalDate value = LocalDateDeserializer.INSTANCE.deserialize(parser, context);
      if (value != null && (value.getYear() < 1 || value.getYear() > MAX_YEAR)) {
        return context.reportInputMismatch(LocalDate.class, "연도가 범위를 벗어났습니다");
      }
      return value;
    }
  }
}
