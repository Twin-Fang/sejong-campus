package com.twinfang.sejongcampus.notification.application.dto.request;

import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** path가 비어 있으면 알림 상세를 연다 */
public record PushTestRequest(
    @NotNull NotificationDomain domain,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 100, message = "제목은 100자까지 적을 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 200, message = "내용은 200자까지 적을 수 있어요.") String body,
    @Size(max = 200, message = "열 화면은 200자까지 적을 수 있어요.")
    @Pattern(regexp = "/(?!/)\\S*", message = "열 화면은 /로 시작하는 주소로 적어 주세요.") String path,
    @NotEmpty(message = "받을 기기를 골라 주세요.") List<@NotNull UUID> deviceIds) {
}
