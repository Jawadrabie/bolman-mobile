package com.bolman.boardingpass

import com.bolman.boardingpass.data.toDomain
import com.bolman.boardingpass.data.toEntity
import com.bolman.boardingpass.domain.Countdown
import com.bolman.boardingpass.domain.countdownTo
import com.bolman.boardingpass.domain.formatTripTime
import com.bolman.boardingpass.domain.reminderTimeFor
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DomainTest {
    @Test
    fun `countdown splits the remaining time`() {
        val departure = 26 * HOUR + 3 * MINUTE + 4_000
        assertEquals(Countdown.Remaining(1, 2, 3, 4), countdownTo(departure, 0))
    }

    @Test
    fun `countdown shows one second until the last moment, then departed`() {
        assertEquals(Countdown.Remaining(0, 0, 0, 1), countdownTo(1_000, 999))
        assertEquals(Countdown.Departed, countdownTo(1_000, 1_000))
    }

    @Test
    fun `reminder is two hours before departure`() {
        assertEquals(8 * HOUR, reminderTimeFor(10 * HOUR, nowMillis = 0))
    }

    @Test
    fun `a late booking is reminded thirty minutes before`() {
        assertEquals(10 * HOUR - 30 * MINUTE, reminderTimeFor(10 * HOUR, nowMillis = 9 * HOUR))
    }

    @Test
    fun `no reminder when it would be too late`() {
        assertNull(reminderTimeFor(10 * HOUR, nowMillis = 10 * HOUR - 10 * MINUTE))
    }

    @Test
    fun `trip time is shown in Syria time`() {
        assertEquals("1970/01/01 03:00", formatTripTime(0))
    }

    @Test
    fun `mapping to a row and back keeps every field`() {
        val original = ticket(passenger = "سامر")
        assertEquals(original, original.toEntity().toDomain())
        val withoutSeats = original.copy(seats = emptyList(), busNumber = null)
        assertEquals(withoutSeats, withoutSeats.toEntity().toDomain())
    }
}
