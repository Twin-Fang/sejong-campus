package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import java.util.List;

/** answeredToday는 오늘 AI가 답한 수다. chat.daily-answers와 견준다 */
public record AppSettingsResponse(List<SettingResponse> settings, long answeredToday) {
}
