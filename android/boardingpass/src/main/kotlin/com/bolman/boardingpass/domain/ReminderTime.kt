package com.bolman.boardingpass.domain

import java.time.Duration

/** Tried in order: a late booking still gets the shorter notice. */
private val leadTimes = listOf(Duration.ofHours(2), Duration.ofMinutes(30))

/** When to remind the passenger, or null when it is already too late to help. */
fun reminderTimeFor(departureMillis: Long, nowMillis: Long): Long? =
    leadTimes.map { departureMillis - it.toMillis() }.firstOrNull { it > nowMillis }
