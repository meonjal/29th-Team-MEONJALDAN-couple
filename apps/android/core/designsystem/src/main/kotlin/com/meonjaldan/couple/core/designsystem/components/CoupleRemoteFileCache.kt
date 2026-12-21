package com.meonjaldan.couple.core.designsystem.components

import android.content.Context
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

/** R2 CDN 파일을 내려받아 디스크에 보관한다. 해석(`decode`)에 실패한 캐시는 지우고 다시 받는다. */
internal class CoupleRemoteFileCache(
    private val directoryName: String,
) {
    suspend fun <T : Any> load(
        context: Context,
        url: String,
        decode: (ByteArray) -> T?,
    ): T? =
        withContext(Dispatchers.IO) {
            val directory = File(context.cacheDir, directoryName).apply { mkdirs() }
            val file = File(directory, sha256(url))
            readFromDisk(file, decode)?.let { return@withContext it }

            val downloaded = fetchBytes(url) ?: return@withContext null
            val decoded = decode(downloaded) ?: return@withContext null
            writeAtomically(directory, file, downloaded)
            pruneIfNeeded(directory)
            decoded
        }

    private fun <T : Any> readFromDisk(
        file: File,
        decode: (ByteArray) -> T?,
    ): T? {
        if (!file.exists() || file.length() <= 0L) return null
        val decoded = runCatching { file.readBytes() }.getOrNull()?.let(decode)
        if (decoded == null) {
            file.delete()
        } else {
            file.setLastModified(System.currentTimeMillis())
        }
        return decoded
    }

    private fun writeAtomically(
        directory: File,
        file: File,
        bytes: ByteArray,
    ) {
        val tmp = runCatching { File.createTempFile("${file.name}_", ".tmp", directory) }.getOrNull() ?: return
        val isWritten = runCatching { tmp.writeBytes(bytes) }.isSuccess
        if (!isWritten || !tmp.renameTo(file)) tmp.delete()
    }

    private fun pruneIfNeeded(directory: File) {
        val files = directory.listFiles()?.filter { it.isFile && !it.name.endsWith(".tmp") } ?: return
        var totalBytes = files.sumOf { it.length() }
        for (file in files.sortedBy { it.lastModified() }) {
            if (totalBytes <= MAX_DISK_BYTES) break
            val size = file.length()
            if (file.delete()) totalBytes -= size
        }
    }

    private fun fetchBytes(url: String): ByteArray? =
        try {
            val connection =
                (URL(url).openConnection() as HttpURLConnection).apply {
                    connectTimeout = TIMEOUT_MILLIS
                    readTimeout = TIMEOUT_MILLIS
                    instanceFollowRedirects = false
                    requestMethod = "GET"
                }
            try {
                if (connection.responseCode in 200..299 && connection.contentLengthLong <= MAX_RESPONSE_BYTES) {
                    readLimited(connection)
                } else {
                    null
                }
            } finally {
                connection.disconnect()
            }
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            null
        }

    private fun readLimited(connection: HttpURLConnection): ByteArray? =
        connection.inputStream.use { input ->
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(8 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read == -1) break
                if (out.size() + read > MAX_RESPONSE_BYTES) return null
                out.write(buffer, 0, read)
            }
            out.toByteArray()
        }

    private fun sha256(input: String): String =
        MessageDigest
            .getInstance("SHA-256")
            .digest(input.toByteArray())
            .joinToString("") { "%02x".format(it) }

    private companion object {
        const val MAX_DISK_BYTES = 50L * 1024L * 1024L
        const val MAX_RESPONSE_BYTES = 10 * 1024 * 1024
        const val TIMEOUT_MILLIS = 10_000
    }
}
