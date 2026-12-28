package com.bolman.boardingpass

import com.bolman.boardingpass.domain.BoardingTicket

const val MINUTE = 60_000L
const val HOUR = 60 * MINUTE

fun ticket(
    id: String = "t1",
    bookingId: String = "b1",
    departure: Long = 10 * HOUR,
    passenger: String? = null,
) = BoardingTicket(
    ticketId = id,
    bookingId = bookingId,
    qrToken = "token-$id",
    code = "BLM-$id",
    passengerName = passenger,
    seats = listOf(10, 11),
    busNumber = "123",
    companyName = "Company",
    origin = "Aleppo",
    destination = "Damascus",
    departureMillis = departure,
    languageTag = "en",
)
