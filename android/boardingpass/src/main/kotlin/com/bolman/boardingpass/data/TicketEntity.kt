package com.bolman.boardingpass.data

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey
import com.bolman.boardingpass.domain.BoardingTicket

@Entity(tableName = "tickets", indices = [Index("bookingId"), Index("departureMillis")])
data class TicketEntity(
    @PrimaryKey val ticketId: String,
    val bookingId: String,
    val qrToken: String,
    val code: String,
    val passengerName: String?,
    val seats: String,
    val busNumber: String?,
    val companyName: String,
    val origin: String,
    val destination: String,
    val departureMillis: Long,
    val languageTag: String,
)

fun BoardingTicket.toEntity() = TicketEntity(
    ticketId = ticketId,
    bookingId = bookingId,
    qrToken = qrToken,
    code = code,
    passengerName = passengerName,
    seats = seats.joinToString(","),
    busNumber = busNumber,
    companyName = companyName,
    origin = origin,
    destination = destination,
    departureMillis = departureMillis,
    languageTag = languageTag,
)

fun TicketEntity.toDomain() = BoardingTicket(
    ticketId = ticketId,
    bookingId = bookingId,
    qrToken = qrToken,
    code = code,
    passengerName = passengerName,
    seats = seats.split(",").mapNotNull(String::toIntOrNull),
    busNumber = busNumber,
    companyName = companyName,
    origin = origin,
    destination = destination,
    departureMillis = departureMillis,
    languageTag = languageTag,
)
