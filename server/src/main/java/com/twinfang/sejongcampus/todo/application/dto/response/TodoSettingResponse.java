package com.twinfang.sejongcampus.todo.application.dto.response;

import java.util.List;

/** connected는 집현캠퍼스를 연결했는지다 */
public record TodoSettingResponse(List<TodoCategoryResponse> categories, boolean showDeadlines, boolean connected) {
}
