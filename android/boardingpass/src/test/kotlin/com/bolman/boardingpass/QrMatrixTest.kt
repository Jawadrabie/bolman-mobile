package com.bolman.boardingpass

import com.bolman.boardingpass.ui.encodeQr
import com.google.zxing.common.BitMatrix
import com.google.zxing.qrcode.decoder.Decoder
import org.junit.Assert.assertEquals
import org.junit.Test

class QrMatrixTest {
    @Test
    fun `a scanner reads back the exact token`() {
        val token = "0123456789abcdef".repeat(4)
        val qr = encodeQr(token)
        val bits = BitMatrix(qr.size)
        for (y in 0 until qr.size) for (x in 0 until qr.size) if (qr.isDark(x, y)) bits.set(x, y)
        assertEquals(token, Decoder().decode(bits).text)
    }
}
