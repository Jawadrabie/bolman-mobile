package com.bolman.boardingpass.data

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(entities = [TicketEntity::class], version = 1)
abstract class BoardingPassDatabase : RoomDatabase() {
    abstract fun ticketDao(): TicketDao

    companion object {
        /** Named in the backup exclusion rules; keep them in step. */
        private const val FILE_NAME = "boarding_pass.db"

        fun open(context: Context): BoardingPassDatabase =
            Room.databaseBuilder(context, BoardingPassDatabase::class.java, FILE_NAME).build()
    }
}
