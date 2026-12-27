package com.twinfang.sejongcampus.studentnews.application.dto.request;

import com.twinfang.sejongcampus.studentnews.core.StudentNewsReportReason;
import jakarta.validation.constraints.NotNull;

public record StudentNewsReportRequest(@NotNull(message = "신고하는 까닭을 골라 주세요.") StudentNewsReportReason reason) {

}
