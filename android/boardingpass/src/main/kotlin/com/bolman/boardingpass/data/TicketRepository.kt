package com.bolman.boardingpass.data

import com.bolman.boardingpass.domain.BoardingTicket
import com.bolman.boardingpass.reminder.ReminderScheduler
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext

fun interface WidgetRefresher {
    suspend fun refresh()
}

/** Keeps the stored tickets, the reminders and the widget telling the same story. */
class TicketRepository(
    private val dao: TicketDao,
    private val reminders: ReminderScheduler,
    private val widget: WidgetRefresher,
    private val io: CoroutineDispatcher,
) {
    fun observeAll(): Flow<List<BoardingTicket>> =
        dao.observeAll().map { rows -> rows.map(TicketEntity::toDomain) }.flowOn(io)

    fun observeBooking(bookingId: String): Flow<List<BoardingTicket>> =
        dao.observeBooking(bookingId).map { rows -> rows.map(TicketEntity::toDomain) }.flowOn(io)

    suspend fun findBooking(bookingId: String): List<BoardingTicket> =
        withContext(io) { dao.findBooking(bookingId).map(TicketEntity::toDomain) }

    suspend fun next(nowMillis: Long): BoardingTicket? = withContext(io) { dao.next(nowMillis)?.toDomain() }

    suspend fun save(bookingId: String, tickets: List<BoardingTicket>) = withContext(io) {
        require(tickets.all { it.bookingId == bookingId }) { "Tickets belong to another booking" }
        dao.replaceBooking(bookingId, tickets.map(BoardingTicket::toEntity))
        val departure = tickets.firstOrNull()?.departureMillis
        if (departure == null) reminders.cancel(bookingId) else reminders.schedule(bookingId, departure)
        widget.refresh()
    }

    suspend fun remove(bookingId: String) = withContext(io) {
        dao.deleteBooking(bookingId)
        reminders.cancel(bookingId)
        widget.refresh()
    }

    /** Called at logout: nothing personal may stay behind. */
    suspend fun clear() = withContext(io) {
        dao.bookingIds().forEach(reminders::cancel)
        dao.deleteAll()
        widget.refresh()
    }
}
