package com.bolman.boardingpass.data

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import kotlinx.coroutines.flow.Flow

@Dao
abstract class TicketDao {
    @Query("SELECT * FROM tickets ORDER BY departureMillis, ticketId")
    abstract fun observeAll(): Flow<List<TicketEntity>>

    @Query("SELECT * FROM tickets WHERE bookingId = :bookingId ORDER BY ticketId")
    abstract fun observeBooking(bookingId: String): Flow<List<TicketEntity>>

    @Query("SELECT * FROM tickets WHERE bookingId = :bookingId ORDER BY ticketId")
    abstract suspend fun findBooking(bookingId: String): List<TicketEntity>

    @Query("SELECT * FROM tickets WHERE departureMillis > :nowMillis ORDER BY departureMillis, ticketId LIMIT 1")
    abstract suspend fun next(nowMillis: Long): TicketEntity?

    @Query("SELECT DISTINCT bookingId FROM tickets")
    abstract suspend fun bookingIds(): List<String>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    protected abstract suspend fun insert(tickets: List<TicketEntity>)

    @Query("DELETE FROM tickets WHERE bookingId = :bookingId")
    abstract suspend fun deleteBooking(bookingId: String)

    @Query("DELETE FROM tickets")
    abstract suspend fun deleteAll()

    /** Changing a booking issues new tickets, so the old ones must go in the same step. */
    @Transaction
    open suspend fun replaceBooking(bookingId: String, tickets: List<TicketEntity>) {
        deleteBooking(bookingId)
        insert(tickets)
    }
}
