package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.core.ExamKind;
import java.util.UUID;

public record TakedownTargetResponse(UUID id, ExamKind kind, String courseName, String instructor, String termName) {
}
