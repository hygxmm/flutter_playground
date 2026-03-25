package com.hygx.flash_im_playground

import android.app.DownloadManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceInfo" -> result.success(
                    mapOf(
                        "brand" to Build.BRAND.lowercase(Locale.ROOT),
                        "isHarmonyOs" to isHarmonyOs(),
                    ),
                )

                "launchStore" -> result.success(
                    openViewIntent(call.argument("url")),
                )

                "launchExternalUrl" -> result.success(
                    openViewIntent(call.argument("url")),
                )

                "downloadApk" -> downloadApk(call, result)
                "canInstallApk" -> result.success(packageManager.canRequestPackageInstalls())
                "openInstallSettings" -> result.success(openInstallSettings())
                "installApk" -> result.success(installApk(call.argument("path")))
                else -> result.notImplemented()
            }
        }
    }

    private fun downloadApk(call: MethodCall, result: MethodChannel.Result) {
        val url = call.argument<String>("url")
        if (url.isNullOrBlank()) {
            result.error("missing_url", "下载地址不能为空。", null)
            return
        }

        val downloadManager = getSystemService(DOWNLOAD_SERVICE) as DownloadManager
        val targetDir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
        val fileName = "flash-im-playground-update.apk"
        val apkFile = File(targetDir, fileName)

        if (apkFile.exists()) {
            apkFile.delete()
        }

        val request = DownloadManager.Request(Uri.parse(url))
            .setTitle("Flash IM Playground 更新包")
            .setDescription("正在下载最新版本")
            .setMimeType("application/vnd.android.package-archive")
            .setNotificationVisibility(
                DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED,
            )
            .setAllowedOverMetered(true)
            .setAllowedOverRoaming(true)
            .setDestinationUri(Uri.fromFile(apkFile))

        val downloadId = downloadManager.enqueue(request)

        thread {
            val query = DownloadManager.Query().setFilterById(downloadId)

            while (true) {
                downloadManager.query(query).use { cursor ->
                    if (!cursor.moveToFirst()) {
                        postDownloadError(result, "download_missing", "无法查询下载状态。")
                        return@thread
                    }

                    when (
                        cursor.getInt(
                            cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS),
                        )
                    ) {
                        DownloadManager.STATUS_SUCCESSFUL -> {
                            runOnUiThread {
                                result.success(
                                    mapOf(
                                        "path" to apkFile.absolutePath,
                                        "fileName" to fileName,
                                    ),
                                )
                            }
                            return@thread
                        }

                        DownloadManager.STATUS_FAILED -> {
                            postDownloadError(result, "download_failed", "APK 下载失败。")
                            return@thread
                        }
                    }
                }

                Thread.sleep(DOWNLOAD_POLL_INTERVAL_MS)
            }
        }
    }

    private fun postDownloadError(
        result: MethodChannel.Result,
        code: String,
        message: String,
    ) {
        runOnUiThread {
            result.error(code, message, null)
        }
    }

    private fun openInstallSettings(): Boolean {
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:$packageName"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        if (!canOpenIntent(intent)) {
            return false
        }

        startActivity(intent)
        return true
    }

    private fun installApk(path: String?): Boolean {
        if (path.isNullOrBlank()) {
            return false
        }

        val apkFile = File(path)
        if (!apkFile.exists()) {
            return false
        }

        val apkUri = FileProvider.getUriForFile(
            this,
            "$packageName.fileprovider",
            apkFile,
        )

        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(apkUri, "application/vnd.android.package-archive")
            .addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION,
            )

        if (!canOpenIntent(intent)) {
            return false
        }

        startActivity(intent)
        return true
    }

    private fun openViewIntent(url: String?): Boolean {
        if (url.isNullOrBlank()) {
            return false
        }

        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (!canOpenIntent(intent)) {
            return false
        }

        startActivity(intent)
        return true
    }

    private fun canOpenIntent(intent: Intent): Boolean {
        return intent.resolveActivity(packageManager) != null
    }

    private fun isHarmonyOs(): Boolean {
        return try {
            val systemProperties = Class.forName("android.os.SystemProperties")
            val getMethod = systemProperties.getDeclaredMethod("get", String::class.java)
            val harmonyVersion =
                getMethod.invoke(systemProperties, "hw_sc.build.platform.version") as? String
                    ?: ""
            harmonyVersion.isNotBlank()
        } catch (_: Throwable) {
            false
        }
    }

    companion object {
        private const val CHANNEL_NAME = "flash_im_playground/app_update"
        private const val DOWNLOAD_POLL_INTERVAL_MS = 500L
    }
}
