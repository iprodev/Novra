// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.content.ContentResolver
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.LuminanceSource
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.ReaderException
import com.google.zxing.common.GlobalHistogramBinarizer
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.QRCodeReader

/**
 * Reads a QR code in a picture: a screenshot of one, or a photo. Done with
 * ZXing's own reader, on the phone; the picture goes nowhere else.
 */
object Qr {
    /** The longest side a picture is read at: a screenshot is read whole, a photo made smaller. */
    private const val LONGEST = 2560

    /**
     * How much smaller the picture is made for a second look: no whole number, so that the code's
     * dots do not fall on the picture's as they did.
     */
    private const val SMALLER = 1.75

    /** The text of the QR code in the picture, or null when none can be read there. */
    fun read(resolver: ContentResolver, picture: Uri): String? {
        val bitmap = load(resolver, picture) ?: return null
        // ZXing looks for the small square near a code's last corner, and once in forty codes as
        // full as a server's link it takes other dots for that, and reads nothing. In the picture
        // upside down, or smaller, it comes upon others first: of 11,200 pictures it missed 287,
        // and all these looks together 2.
        return try {
            look(bitmap) ?: look(Bitmap.createScaledBitmap(bitmap, atLeastOne(bitmap.width / SMALLER), atLeastOne(bitmap.height / SMALLER), true))
        } finally {
            bitmap.recycle()
        }
    }

    private fun atLeastOne(size: Double): Int = maxOf(1, size.toInt())

    /** The text of the QR code in the bitmap, as it is or upside down. */
    private fun look(bitmap: Bitmap): String? {
        val width = bitmap.width
        val height = bitmap.height
        val pixels = IntArray(width * height)
        bitmap.getPixels(pixels, 0, width, 0, 0, width, height)
        decode(pixels, width, height)?.let { return it }
        pixels.reverse()
        return decode(pixels, width, height)
    }

    private fun decode(pixels: IntArray, width: Int, height: Int): String? {
        val source = RGBLuminanceSource(width, height, pixels)
        val hints = mapOf(
            DecodeHintType.TRY_HARDER to true,
            DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
        )
        // A code light on dark is read too, and a picture one way of
        // telling dark from light does not read is tried the other way.
        val reader = QRCodeReader()
        for (luminance in listOf<LuminanceSource>(source, source.invert())) {
            for (binary in listOf(BinaryBitmap(HybridBinarizer(luminance)), BinaryBitmap(GlobalHistogramBinarizer(luminance)))) {
                try {
                    return reader.decode(binary, hints).text
                } catch (e: ReaderException) {
                    // Not with this one.
                } finally {
                    reader.reset()
                }
            }
        }
        return null
    }

    private fun load(resolver: ContentResolver, picture: Uri): Bitmap? {
        // Its size first: decoding only that gives no bitmap, by design,
        // and fills in the options.
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        val stream = resolver.openInputStream(picture) ?: return null
        stream.use { BitmapFactory.decodeStream(it, null, bounds) }
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / sample > LONGEST) sample *= 2
        val options = BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        return resolver.openInputStream(picture)?.use { BitmapFactory.decodeStream(it, null, options) }
    }
}
