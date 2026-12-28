package com.bolman.boardingpass.ui

import com.google.zxing.BarcodeFormat
import com.google.zxing.EncodeHintType
import com.google.zxing.qrcode.QRCodeWriter
import com.google.zxing.qrcode.decoder.ErrorCorrectionLevel

/** Dark modules of a QR code, without the quiet zone. */
data class QrMatrix(val size: Int, private val dark: List<Boolean>) {
    fun isDark(x: Int, y: Int) = dark[y * size + x]
}

/** Level M matches the Flutter ticket: larger modules scan better off a phone screen. */
fun encodeQr(content: String): QrMatrix {
    val hints = mapOf(EncodeHintType.ERROR_CORRECTION to ErrorCorrectionLevel.M, EncodeHintType.MARGIN to 0)
    val bits = QRCodeWriter().encode(content, BarcodeFormat.QR_CODE, 0, 0, hints)
    return QrMatrix(bits.width, List(bits.width * bits.height) { bits[it % bits.width, it / bits.width] })
}
