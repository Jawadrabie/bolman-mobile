package com.bolman.boardingpass.domain

import java.time.Instant
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.Locale

/** Trips are shown in Syria time wherever the phone is, as in the Flutter app. */
private val syria = ZoneOffset.ofHours(3)
private val formatter = DateTimeFormatter.ofPattern("yyyy/MM/dd HH:mm", Locale.ENGLISH).withZone(syria)

fun formatTripTime(millis: Long): String = formatter.format(Instant.ofEpochMilli(millis))
