package com.girlified.girlified

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import com.girlified.girlified.moderation.AccessibilityTextExtractionHelper
import com.girlified.girlified.moderation.FullPageWarningOverlayManager
import com.girlified.girlified.moderation.ProtectionKeywordMatcher

class SaifeAccessibilityService : AccessibilityService() {

    private val TAG = "SaifeAccessibility"
    private val DETECT_TAG = "SAFETY_APP_DETECT"
    private var windowManager: WindowManager? = null
    private var fullPageOverlayManager: FullPageWarningOverlayManager? = null
    private var isProtectionActive = false
    private var blockSuppressedUntilMs: Long = 0L
    private val blockSuppressDurationMs = 45_000L
    private var pendingEvent: AccessibilityEvent? = null

    private val defaultTargetApps = setOf(
        // TIKTOK
        "com.zhiliaoapp.musically",
        "com.zhiliaoapp.musically.go",
        // INSTAGRAM
        "com.instagram.lite",
        "com.instagram.android",
        // YOUTUBE
        "com.google.android.youtube",
        // X(TWITTER)
        "com.twitter.android",
        "com.x.android",
        // SNAPCHAT
        "com.snapchat.android",
    )

    private val controlReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                "com.girlified.saife.SET_PROTECTION" -> {
                    val active = intent.getBooleanExtra("active", false)
                    isProtectionActive = active
                    if (!active) {
                        fullPageOverlayManager?.dismiss()
                    } else {
                        scheduleUpdate()
                    }
                    Log.d(TAG, "Protection active set to: $isProtectionActive via broadcast")
                }
                "com.girlified.saife.DISMISS_BLOCK_OVERLAY" -> {
                    fullPageOverlayManager?.dismiss()
                }
                "com.girlified.saife.UPDATE_PROTECTED_APPS" -> {
                    applyMonitoredPackages()
                }
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var pendingUpdate = false
    private val updateRunnable = Runnable {
        pendingUpdate = false
        updateContentModeration()
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d(TAG, "Girlified Accessibility Service Connected")

        val info = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                AccessibilityEvent.TYPE_VIEW_SCROLLED or
                AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED or
                AccessibilityEvent.TYPE_VIEW_TEXT_SELECTION_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS or
                AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS
            notificationTimeout = 50
            packageNames = getEnabledPackages().toTypedArray()
        }

        serviceInfo = info
        isProtectionActive = true
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        fullPageOverlayManager = windowManager?.let { wm ->
            FullPageWarningOverlayManager(
                windowManager = wm,
                context = this,
                onContinue = { onContinueInSocialApp() },
                onExitApp = { exitSocialMediaApp() },
            )
        }

        try {
            val filter = IntentFilter().apply {
                addAction("com.girlified.saife.SET_PROTECTION")
                addAction("com.girlified.saife.DISMISS_BLOCK_OVERLAY")
                addAction("com.girlified.saife.UPDATE_PROTECTED_APPS")
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(controlReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(controlReceiver, filter)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error registering receiver", e)
        }

        Log.d(TAG, "Service configured to monitor: ${getEnabledPackages().joinToString()}")
    }

    private fun getEnabledPackages(): Set<String> {
        val prefs = getSharedPreferences("GirlifiedPrefs", Context.MODE_PRIVATE)
        val stored = prefs.getStringSet("protection_enabled_packages", null)
        return stored?.takeIf { it.isNotEmpty() } ?: defaultTargetApps
    }

    private fun applyMonitoredPackages() {
        try {
            val packages = getEnabledPackages()
            val info = serviceInfo ?: return
            info.packageNames = packages.toTypedArray()
            serviceInfo = info
            Log.d(TAG, "Updated monitored packages: ${packages.joinToString()}")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to update monitored packages", e)
        }
    }

    private fun isMonitoringEnabled(): Boolean {
        val prefs = getSharedPreferences("GirlifiedPrefs", Context.MODE_PRIVATE)
        return prefs.getBoolean("accessibility_monitoring_enabled", true)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        val monitoringEnabled = isMonitoringEnabled()
        if (!isProtectionActive || !monitoringEnabled) {
            if (!monitoringEnabled) {
                fullPageOverlayManager?.dismiss()
            }
            return
        }

        val packageName = event.packageName?.toString() ?: return
        if (!getEnabledPackages().contains(packageName)) {
            return
        }

        pendingEvent?.recycle()
        pendingEvent = AccessibilityEvent.obtain(event)
        scheduleUpdate()
    }

    private fun scheduleUpdate() {
        if (!pendingUpdate) {
            pendingUpdate = true
            handler.postDelayed(updateRunnable, 50)
        }
    }

    private fun getActiveKeywords(): Set<String> {
        val prefs = getSharedPreferences("GirlifiedPrefs", Context.MODE_PRIVATE)
        val stored = prefs.getStringSet("protection_keywords", emptySet()) ?: emptySet()
        return stored.map { it.trim().lowercase() }.filter { it.isNotEmpty() }.toSet()
    }

    private fun updateContentModeration() {
        val event = pendingEvent
        pendingEvent = null

        try {
            val manager = fullPageOverlayManager ?: return

            if (System.currentTimeMillis() < blockSuppressedUntilMs) {
                if (manager.isShowing) manager.dismiss()
                return
            }

            if (manager.isShowing) return

            val activeKeywords = getActiveKeywords()
            if (activeKeywords.isEmpty()) {
                manager.dismiss()
                return
            }

            val allScrapedTexts = LinkedHashSet<String>()
            var matchedKeyword = ""
            var currentPackage = event?.packageName?.toString() ?: "unknown"
            var eventTextCount = 0

            if (event != null) {
                val eventTexts = AccessibilityTextExtractionHelper.extractStringsFromEvent(event)
                eventTextCount = eventTexts.size
                currentPackage = event.packageName?.toString() ?: currentPackage
                processScrapedStrings(
                    strings = eventTexts,
                    keywords = activeKeywords,
                    allScrapedTexts = allScrapedTexts,
                ) { keyword ->
                    if (matchedKeyword.isEmpty()) matchedKeyword = keyword
                }
            }

            forEachWindowRoot { root, packageName ->
                val pkg = packageName ?: currentPackage
                if (pkg != "unknown") currentPackage = pkg
                collectTextsAndMatch(
                    node = root,
                    packageName = pkg,
                    keywords = activeKeywords,
                    allScrapedTexts = allScrapedTexts,
                ) { keyword ->
                    if (matchedKeyword.isEmpty()) matchedKeyword = keyword
                }
            }

            if (currentPackage == "unknown") return

            logInstagramDiagnostics(
                packageName = currentPackage,
                eventType = event?.eventType,
                eventTextCount = eventTextCount,
                totalScrapedCount = allScrapedTexts.size,
                keywordCount = activeKeywords.size,
                scrapedSample = allScrapedTexts.firstOrNull(),
                matchedKeyword = matchedKeyword,
            )

            if (allScrapedTexts.isNotEmpty()) {
                sendScrapedTextsToFlutter(allScrapedTexts.toList(), currentPackage)
            }

            if (matchedKeyword.isEmpty()) {
                return
            }

            val metrics = resources.displayMetrics
            val shown = manager.show(matchedKeyword, metrics.widthPixels, metrics.heightPixels)
            if (shown) {
                sendContentBlockedBroadcast(currentPackage)
                Log.d(
                    DETECT_TAG,
                    "Full-page block shown for keyword=$matchedKeyword package=$currentPackage " +
                        "(activeKeywords=${activeKeywords.size})",
                )
            } else if (AccessibilityTextExtractionHelper.isInstagramPackage(currentPackage)) {
                Log.w(
                    DETECT_TAG,
                    "Instagram match keyword=$matchedKeyword but overlay show() returned false",
                )
            }
        } catch (e: Exception) {
            Log.e(DETECT_TAG, "Error during content moderation — skipping pass", e)
        } finally {
            event?.recycle()
        }
    }

    private fun forEachWindowRoot(action: (AccessibilityNodeInfo, String?) -> Unit) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            val windowList = windows
            if (!windowList.isNullOrEmpty()) {
                for (window in windowList) {
                    val root = window.root ?: continue
                    try {
                        action(root, root.packageName?.toString())
                    } finally {
                        root.recycle()
                    }
                }
                return
            }
        }

        val root = rootInActiveWindow ?: return
        try {
            action(root, root.packageName?.toString())
        } finally {
            root.recycle()
        }
    }

    private fun processScrapedStrings(
        strings: List<String>,
        keywords: Set<String>,
        allScrapedTexts: MutableSet<String>,
        onMatch: (String) -> Unit,
    ) {
        for (raw in strings) {
            if (raw.isBlank()) continue
            allScrapedTexts.add(raw)
            findMatchedKeyword(raw, keywords)?.let(onMatch)
        }
    }

    private fun collectTextsAndMatch(
        node: AccessibilityNodeInfo,
        packageName: String,
        keywords: Set<String>,
        allScrapedTexts: MutableSet<String>,
        onMatch: (String) -> Unit,
    ) {
        try {
            processScrapedStrings(
                strings = AccessibilityTextExtractionHelper.extractStringsFromNode(node, packageName),
                keywords = keywords,
                allScrapedTexts = allScrapedTexts,
                onMatch = onMatch,
            )

            for (i in 0 until node.childCount) {
                val child = node.getChild(i) ?: continue
                try {
                    collectTextsAndMatch(child, packageName, keywords, allScrapedTexts, onMatch)
                } finally {
                    child.recycle()
                }
            }
        } catch (e: Exception) {
            Log.w(DETECT_TAG, "Node traversal error — continuing", e)
        }
    }

    private fun logInstagramDiagnostics(
        packageName: String,
        eventType: Int?,
        eventTextCount: Int,
        totalScrapedCount: Int,
        keywordCount: Int,
        scrapedSample: String?,
        matchedKeyword: String,
    ) {
        if (!AccessibilityTextExtractionHelper.isInstagramPackage(packageName)) return

        val samplePreview = scrapedSample
            ?.take(100)
            ?.replace("\n", " ")
            ?: "(none)"

        Log.d(
            DETECT_TAG,
            "Instagram scrape eventType=$eventType eventTexts=$eventTextCount " +
                "totalTexts=$totalScrapedCount keywords=$keywordCount " +
                "sample=\"$samplePreview\" matched=${matchedKeyword.ifEmpty { "(none)" }}",
        )
    }

    private fun findMatchedKeyword(text: String, keywords: Set<String>): String? {
        return ProtectionKeywordMatcher.findMatch(text, keywords)
    }

    private fun onContinueInSocialApp() {
        Log.d(DETECT_TAG, "Continue — dismissing block, user stays in social app")
        blockSuppressedUntilMs = System.currentTimeMillis() + blockSuppressDurationMs
        handler.removeCallbacks(updateRunnable)
        pendingUpdate = false
    }

    private fun exitSocialMediaApp() {
        Log.d(DETECT_TAG, "Exit App — leaving social media app")
        blockSuppressedUntilMs = System.currentTimeMillis() + blockSuppressDurationMs
        handler.removeCallbacks(updateRunnable)
        pendingUpdate = false
        try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (e: Exception) {
            Log.e(DETECT_TAG, "Failed to exit social app via HOME", e)
        }
    }

    private fun sendScrapedTextsToFlutter(texts: List<String>, packageName: String) {
        try {
            val intent = Intent("com.girlified.saife.TEXT_SCRAPED").apply {
                setPackage(applicationContext.packageName)
                putStringArrayListExtra("texts", ArrayList(texts))
                putExtra("package", packageName)
                putExtra("timestamp", System.currentTimeMillis())
            }
            sendBroadcast(intent)
        } catch (e: Exception) {
            Log.e(DETECT_TAG, "Error sending scraped texts to Flutter", e)
        }
    }

    private fun sendContentBlockedBroadcast(packageName: String) {
        try {
            val intent = Intent("com.girlified.saife.CONTENT_BLOCKED").apply {
                setPackage(applicationContext.packageName)
                putExtra("event", "content_blocked")
                putExtra("data", packageName)
                putExtra("timestamp", System.currentTimeMillis())
            }
            sendBroadcast(intent)
        } catch (e: Exception) {
            Log.e(DETECT_TAG, "Error sending content blocked broadcast", e)
        }
    }

    override fun onInterrupt() {
        Log.d(TAG, "Girlified Service Interrupted")
        isProtectionActive = false
        fullPageOverlayManager?.dismiss()
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "Girlified Service Destroyed")
        isProtectionActive = false
        pendingEvent?.recycle()
        pendingEvent = null
        fullPageOverlayManager?.dismiss()
        try {
            unregisterReceiver(controlReceiver)
        } catch (_: Exception) {
        }
    }

    companion object {
        const val EXTRA_OPEN_PROTECTION_DASHBOARD = "open_protection_dashboard"

        fun isServiceEnabled(context: Context): Boolean {
            val packageName = context.packageName
            val serviceName = "$packageName/${SaifeAccessibilityService::class.java.canonicalName}"
            val enabledServices = android.provider.Settings.Secure.getString(
                context.contentResolver,
                android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ) ?: return false
            return enabledServices.contains(serviceName)
        }
    }
}
