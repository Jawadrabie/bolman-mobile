package com.bolman.boardingpass

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import app.cash.turbine.test
import com.bolman.boardingpass.data.BoardingPassDatabase
import com.bolman.boardingpass.data.TicketRepository
import com.bolman.boardingpass.reminder.ReminderScheduler
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

/** Runs the real DAO against an in-memory database. */
@RunWith(AndroidJUnit4::class)
@Config(sdk = [34])
class TicketRepositoryTest {
    private class FakeReminders : ReminderScheduler {
        val scheduled = mutableMapOf<String, Long>()

        override fun schedule(bookingId: String, departureMillis: Long) {
            scheduled[bookingId] = departureMillis
        }

        override fun cancel(bookingId: String) {
            scheduled.remove(bookingId)
        }
    }

    private lateinit var database: BoardingPassDatabase
    private lateinit var repository: TicketRepository
    private val reminders = FakeReminders()
    private var widgetRefreshes = 0

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(context, BoardingPassDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        repository = TicketRepository(database.ticketDao(), reminders, { widgetRefreshes++ }, Dispatchers.Unconfined)
    }

    @After
    fun tearDown() = database.close()

    @Test
    fun `saving a changed booking replaces its old tickets and moves the reminder`() = runTest {
        repository.save("b1", listOf(ticket("old1"), ticket("old2")))
        repository.save("b1", listOf(ticket("new", departure = 20 * HOUR)))

        assertEquals(listOf("new"), repository.findBooking("b1").map { it.ticketId })
        assertEquals(mapOf("b1" to 20 * HOUR), reminders.scheduled)
        assertEquals(2, widgetRefreshes)
    }

    @Test
    fun `removing a booking keeps the others and cancels its reminder`() = runTest {
        repository.save("b1", listOf(ticket("t1", "b1")))
        repository.save("b2", listOf(ticket("t2", "b2")))
        repository.remove("b1")

        assertEquals(emptyList<Any>(), repository.findBooking("b1"))
        assertEquals(setOf("b2"), reminders.scheduled.keys)
    }

    @Test
    fun `clear leaves no tickets and no reminders`() = runTest {
        repository.save("b1", listOf(ticket("t1", "b1")))
        repository.save("b2", listOf(ticket("t2", "b2")))
        repository.clear()

        assertNull(repository.next(0))
        assertEquals(emptyMap<String, Long>(), reminders.scheduled)
    }

    @Test
    fun `next skips departed trips and picks the nearest`() = runTest {
        repository.save("past", listOf(ticket("t0", "past", departure = 1 * HOUR)))
        repository.save("far", listOf(ticket("t2", "far", departure = 9 * HOUR)))
        repository.save("near", listOf(ticket("t1", "near", departure = 5 * HOUR)))

        assertEquals("near", repository.next(2 * HOUR)?.bookingId)
        assertNull(repository.next(9 * HOUR))
    }

    @Test
    fun `observers see every change`() = runTest {
        repository.observeAll().test {
            assertEquals(0, awaitItem().size)
            repository.save("b1", listOf(ticket()))
            assertEquals(1, awaitItem().size)
            repository.remove("b1")
            assertEquals(0, awaitItem().size)
        }
    }

    @Test
    fun `tickets of another booking are refused`() {
        assertThrows(IllegalArgumentException::class.java) {
            runTest { repository.save("b1", listOf(ticket(bookingId = "b2"))) }
        }
    }
}
