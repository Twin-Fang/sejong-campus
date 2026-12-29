package com.twinfang.sejongcampus.mcp.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.mcp.core.McpScope;
import io.modelcontextprotocol.spec.McpSchema.CallToolResult;
import jakarta.validation.ConstraintViolationException;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

/** 모든 도구가 거치는 곳. 범위를 확인해야만 회원 id를 얻을 수 있어 확인을 빠뜨린 도구를 만들 수 없다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class McpToolRunner {

  private final JsonMapper jsonMapper;

  /** AI가 고쳐서 다시 부를 수 있는 오류는 까닭을 돌려주고, 나머지는 로그에만 남긴다 */
  public CallToolResult run(McpScope scope, Function<UUID, Object> tool) {
    Authentication student = SecurityContextHolder.getContext().getAuthentication();
    if (student.getAuthorities().stream().noneMatch(it -> scope.getValue().equals(it.getAuthority()))) {
      return error("허용하지 않은 일이에요. 세종캠퍼스를 다시 연결하면서 '" + scope.getDescription() + "'(" + scope.getValue() + ")를 허용해야 해요.");
    }
    try {
      return CallToolResult.builder().addTextContent(jsonMapper.writeValueAsString(tool.apply(UUID.fromString(student.getName())))).build();
    } catch (ConstraintViolationException e) {
      return error(e.getConstraintViolations().stream()
          .map(it -> it.getPropertyPath().toString().replaceFirst("^[^.]*\\.[^.]*\\.", "") + ": " + it.getMessage()).sorted().collect(Collectors.joining("\n")));
    } catch (CustomException e) {
      return error(e.getMessage());
    } catch (RuntimeException e) {
      log.error("MCP 도구 오류: {}", scope, e);
      return error("지금은 할 수 없어요. 잠시 뒤 다시 시도해 주세요.");
    }
  }

  private CallToolResult error(String message) {
    return CallToolResult.builder().addTextContent(message).isError(true).build();
  }
}
