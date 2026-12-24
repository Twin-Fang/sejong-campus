package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.LocalDate;

public record LogFileResponse(LocalDate date, long size) {

}
