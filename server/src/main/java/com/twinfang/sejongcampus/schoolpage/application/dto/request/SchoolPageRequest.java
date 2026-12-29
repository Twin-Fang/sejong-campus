package com.twinfang.sejongcampus.schoolpage.application.dto.request;

import com.twinfang.sejongcampus.search.application.dto.request.NoticeChunkRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import java.util.List;

public record SchoolPageRequest(@NotBlank String url, @NotBlank String title, @NotEmpty List<@Valid NoticeChunkRequest> chunks) {
}
