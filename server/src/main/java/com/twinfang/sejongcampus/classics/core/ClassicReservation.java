package com.twinfang.sejongcampus.classics.core;

import java.time.LocalDate;

public record ClassicReservation(String id, String title, LocalDate date, String start, String end, String place, boolean cancelable) {
}
