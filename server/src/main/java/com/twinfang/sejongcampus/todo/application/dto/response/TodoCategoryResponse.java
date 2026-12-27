package com.twinfang.sejongcampus.todo.application.dto.response;

import java.util.UUID;

public record TodoCategoryResponse(UUID id, String name, int tone, boolean friendsVisible) {
}
