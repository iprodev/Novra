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

    /** The text of the QR code in the picture, or null when none can be read there. */
    fun read(resolver: ContentResolver, picture: Uri): String? {
        val bitmap = load(resolver, picture) ?: return null
        val width = bitmap.width
        val height = bitmap.height
        val pixels = IntArray(width * height)
        bitmap.getPixels(pixels, 0, width, 0, 0, width, height)
        bitmap.recycle()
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
