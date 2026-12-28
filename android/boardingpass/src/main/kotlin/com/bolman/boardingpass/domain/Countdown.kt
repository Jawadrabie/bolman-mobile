package com.bolman.boardingpass.domain

sealed interface Countdown {
    data class Remaining(val days: Int, val hours: Int, val minutes: Int, val seconds: Int) : Countdown

    data object Departed : Countdown
}

fun countdownTo(departureMillis: Long, nowMillis: Long): Countdown {
    val totalSeconds = (departureMillis - nowMillis + 999) / 1000
    if (departureMillis <= nowMillis) return Countdown.Departed
    return Countdown.Remaining(
        days = (totalSeconds / 86_400).toInt(),
        hours = (totalSeconds % 86_400 / 3_600).toInt(),
        minutes = (totalSeconds % 3_600 / 60).toInt(),
        seconds = (totalSeconds % 60).toInt(),
    )
}
