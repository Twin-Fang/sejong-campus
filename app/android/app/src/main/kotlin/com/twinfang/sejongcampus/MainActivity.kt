package com.twinfang.sejongcampus

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import android.view.WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
import android.view.WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

private const val QUIET_CHANNEL = "QUIET"
private const val SCHOOL_APP = "kr.ac.sejong.smartcampus"
private val AVATARS = listOf("GATE", "S", "E", "J", "O", "N", "G")

// 얼굴과 지문 확인(local_auth)이 FragmentActivity에서만 뜬다
class MainActivity : FlutterFragmentActivity() {
    // activity-alias로 켜면 alias의 meta-data를 읽어서 비어 있으므로, 항상 이 화면의 값을 읽는다
    override fun getMetaData(): Bundle? = packageManager
        .getActivityInfo(ComponentName(this, MainActivity::class.java), PackageManager.GET_META_DATA)
        .metaData

    // 꺼졌던 앱을 최근 앱에서 다시 열면 처음에 켠 초대 링크가 또 와서, 닫은 초대가 다시 열린다
    override fun onCreate(savedInstanceState: Bundle?) {
        val isFromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState != null || isFromHistory) intent.data = null
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerKakaoMap(flutterEngine, this, lifecycle)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/app_icon")
            .setMethodCallHandler { call, result ->
                val avatar = call.arguments as? String
                if (call.method != "set" || avatar == null || avatar !in AVATARS) {
                    result.notImplemented()
                } else {
                    setAppIcon(avatar)
                    result.success(null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/school_app")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    val launch = packageManager.getLaunchIntentForPackage(SCHOOL_APP)
                    launch?.let(::startActivity)
                    result.success(launch != null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "name" -> result.success("${Build.MODEL} (Android ${Build.VERSION.RELEASE})")
                    "openSettings" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
                        result.success(null)
                    }
                    "openSecuritySettings" -> {
                        startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
                        result.success(null)
                    }
                    // 최근 앱 화면에 관리 내용이 보이지 않게 한다. 화면 캡처는 막지 않는다
                    "setRecentsVisible" -> {
                        setRecentsScreenshotEnabled(call.arguments as Boolean)
                        result.success(null)
                    }
                    "setBright" -> {
                        setBright(call.arguments as Boolean)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/share")
            .setMethodCallHandler { call, result ->
                val text = call.arguments as? String
                if (call.method != "text" || text == null) {
                    result.notImplemented()
                } else {
                    val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
                    startActivity(Intent.createChooser(send, null))
                    result.success(null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/photo")
            .setMethodCallHandler { call, result ->
                val png = call.arguments as? ByteArray
                if (call.method != "toJpeg" || png == null) {
                    result.notImplemented()
                } else {
                    thread {
                        val jpeg = toJpeg(png)
                        runOnUiThread {
                            if (jpeg == null) result.error("TO_JPEG_FAILED", null, null) else result.success(jpeg)
                        }
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/notifications")
            .setMethodCallHandler { call, result ->
                val labels = call.arguments as? Map<*, *>
                if (call.method != "setChannels" || labels == null) {
                    result.notImplemented()
                } else {
                    setChannels(labels)
                    result.success(null)
                }
            }
    }

    // 이 창에만 걸려서 휴대폰의 밝기 설정은 바뀌지 않는다
    private fun setBright(isOn: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (isOn) window.addFlags(flag) else window.clearFlags(flag)
        window.attributes = window.attributes.apply {
            screenBrightness = if (isOn) BRIGHTNESS_OVERRIDE_FULL else BRIGHTNESS_OVERRIDE_NONE
        }
    }

    private fun toJpeg(png: ByteArray): ByteArray? {
        val bitmap = BitmapFactory.decodeByteArray(png, 0, png.size) ?: return null
        val output = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 85, output)
        bitmap.recycle()
        return output.toByteArray()
    }

    // 이름은 서버가 보내는 채널과 같다
    private fun setChannels(labels: Map<*, *>) {
        val channels = labels.map { (id, name) ->
            NotificationChannel(id as String, name as String, NotificationManager.IMPORTANCE_DEFAULT)
        }
        val quiet = NotificationChannel(QUIET_CHANNEL, "소리 없이 받는 알림", NotificationManager.IMPORTANCE_LOW)
        getSystemService(NotificationManager::class.java).createNotificationChannels(channels + quiet)
    }

    private fun alias(avatar: String) = ComponentName(this, "${javaClass.`package`!!.name}.AppIcon_$avatar")

    private fun setAppIcon(target: String) {
        val state = packageManager.getComponentEnabledSetting(alias(target))
        // 이미 그 아이콘이면 건드리지 않는다 (바꾸면 최근 앱에서 사라질 수 있다)
        if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
            (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && target == AVATARS.first())
        ) {
            return
        }
        // 켠 다음에 끈다: 런처 아이콘이 하나도 없는 순간이 없게
        setEnabled(target, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
        (AVATARS - target).forEach { setEnabled(it, PackageManager.COMPONENT_ENABLED_STATE_DISABLED) }
    }

    private fun setEnabled(avatar: String, state: Int) =
        packageManager.setComponentEnabledSetting(alias(avatar), state, PackageManager.DONT_KILL_APP)
}
