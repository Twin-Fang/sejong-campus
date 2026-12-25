package com.twinfang.sejongcampus.todo.application.dto.response;

import java.time.LocalDate;

public record TodoCountResponse(LocalDate date, int total, int done) {
}
