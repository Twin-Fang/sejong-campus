package com.twinfang.sejongcampus

import android.content.ComponentName
import android.content.pm.PackageManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private val AVATARS = listOf("GATE", "S", "E", "J", "O", "N", "G")

class MainActivity : FlutterActivity() {
    // activity-alias로 켜면 alias의 meta-data를 읽어서 비어 있으므로, 항상 이 화면의 값을 읽는다
    override fun getMetaData(): Bundle? = packageManager
        .getActivityInfo(ComponentName(this, MainActivity::class.java), PackageManager.GET_META_DATA)
        .metaData

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
