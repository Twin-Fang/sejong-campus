package com.twinfang.sejongcampus

import android.os.Bundle
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import java.io.IOException

/** 이미 만든 PDF를 그대로 인쇄 창에 넘긴다 */
class PdfPrintAdapter(private val name: String, private val pdf: ByteArray) : PrintDocumentAdapter() {
    override fun onLayout(
        before: PrintAttributes?, after: PrintAttributes, signal: CancellationSignal, callback: LayoutResultCallback, extras: Bundle?,
    ) {
        val info = PrintDocumentInfo.Builder(name).setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build()
        callback.onLayoutFinished(info, false)
    }

    override fun onWrite(pages: Array<PageRange>, target: ParcelFileDescriptor, signal: CancellationSignal, callback: WriteResultCallback) {
        try {
            ParcelFileDescriptor.AutoCloseOutputStream(target).use { it.write(pdf) }
            callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
        } catch (error: IOException) {
            callback.onWriteFailed(error.message)
        }
    }
}
