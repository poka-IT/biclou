package legal.p2p.biclou

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private var rideWake: PowerManager.WakeLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // During a ride, out of the front: keeps the processor running so
        // that the reads of trips/ongoing keep their pace with the screen
        // off (lib/platform/ride_alerts.dart, keepAwake).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "legal.p2p.biclou/ride_wake")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hold" -> {
                        val ms = call.argument<Number>("ms")?.toLong()
                        if (ms == null || ms <= 0) {
                            releaseRideWake()
                        } else {
                            // Not reference counted: each hold replaces the
                            // previous timeout.
                            val lock = rideWake ?: (getSystemService(Context.POWER_SERVICE) as PowerManager)
                                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "biclou:ride")
                                .apply { setReferenceCounted(false) }
                                .also { rideWake = it }
                            lock.acquire(ms)
                        }
                        result.success(null)
                    }
                    "release" -> {
                        releaseRideWake()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // GitHub APK self-updater seam (lib/platform/app_updater.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "legal.p2p.biclou/app_updater")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installInfo" -> {
                        result.success(
                            mapOf(
                                "installerPackage" to installerPackageName(),
                                "signingCertSha256" to installedSigningCerts().firstOrNull(),
                            ),
                        )
                    }
                    "canRequestPackageInstalls" -> {
                        val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            packageManager.canRequestPackageInstalls()
                        result.success(allowed)
                    }
                    "openInstallPermissionSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName"),
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(null)
                    }
                    "verifyApkSignatureMatchesApp" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.success(false)
                        } else {
                            val file = resolveUpdateApk(path)
                            result.success(file != null && apkSignatureMatchesInstalled(file))
                        }
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        val file = if (path != null) resolveUpdateApk(path) else null
                        if (file == null) {
                            result.error("invalid_apk", "APK not found in updates cache", null)
                        } else {
                            try {
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.updater",
                                    file,
                                )
                                val intent = Intent(Intent.ACTION_VIEW).apply {
                                    setDataAndType(uri, "application/vnd.android.package-archive")
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(null)
                            } catch (e: Exception) {
                                result.error("install_failed", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // The Dart side that reads the ride goes with the engine.
        releaseRideWake()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun releaseRideWake() {
        rideWake?.takeIf { it.isHeld }?.release()
    }

    private fun installerPackageName(): String? = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.getInstallSourceInfo(packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            packageManager.getInstallerPackageName(packageName)
        }
    } catch (_: Exception) {
        null
    }

    private fun resolveUpdateApk(path: String): File? {
        return try {
            val updatesDir = File(cacheDir, "updates").canonicalFile
            val candidate = File(path).canonicalFile
            val withinUpdates = candidate.path.startsWith(updatesDir.path + File.separator)
            if (withinUpdates && candidate.isFile && candidate.name.endsWith(".apk")) {
                candidate
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun installedSigningCerts(): Set<String> = try {
        val info = getPackageInfoCompat(packageName)
        signingCertSha256Set(info)
    } catch (_: Exception) {
        emptySet()
    }

    private fun apkSignatureMatchesInstalled(apkFile: File): Boolean {
        val installed = installedSigningCerts()
        if (installed.isEmpty()) return false
        val archive = try {
            val info = getPackageArchiveInfoCompat(apkFile.path) ?: return false
            if (info.packageName != packageName) return false
            signingCertSha256Set(info)
        } catch (_: Exception) {
            return false
        }
        return archive.isNotEmpty() && archive == installed
    }

    private fun getPackageInfoCompat(pkg: String): PackageInfo {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(
                pkg,
                PackageManager.PackageInfoFlags.of(PackageManager.GET_SIGNING_CERTIFICATES.toLong()),
            )
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(pkg, PackageManager.GET_SIGNING_CERTIFICATES)
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(pkg, PackageManager.GET_SIGNATURES)
        }
    }

    private fun getPackageArchiveInfoCompat(apkPath: String): PackageInfo? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageArchiveInfo(
                apkPath,
                PackageManager.PackageInfoFlags.of(PackageManager.GET_SIGNING_CERTIFICATES.toLong()),
            )
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            @Suppress("DEPRECATION")
            packageManager.getPackageArchiveInfo(apkPath, PackageManager.GET_SIGNING_CERTIFICATES)
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageArchiveInfo(apkPath, PackageManager.GET_SIGNATURES)
        }
    }

    private fun signingCertSha256Set(info: PackageInfo): Set<String> {
        val signatures: Array<Signature> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = info.signingInfo ?: return emptySet()
            if (signingInfo.hasMultipleSigners()) {
                signingInfo.apkContentsSigners
            } else {
                signingInfo.signingCertificateHistory
            }
        } else {
            @Suppress("DEPRECATION")
            info.signatures ?: emptyArray()
        }
        return signatures.map { sha256Hex(it.toByteArray()) }.toSet()
    }

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString(":") { "%02X".format(it) }
    }
}
