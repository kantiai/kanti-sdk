package com.kantiai.tts

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.net.Uri

internal object KantiContextHolder {
    @Volatile
    var appContext: Context? = null
}

/**
 * Captures applicationContext at process startup so AudioManager audio focus works
 * automatically without requiring an explicit init call.
 */
class KantiInitProvider : ContentProvider() {
    override fun onCreate(): Boolean {
        KantiContextHolder.appContext = context?.applicationContext
        return true
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?
    ): Cursor? = null

    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0
    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?
    ): Int = 0
}
