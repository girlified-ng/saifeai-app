package com.girlified.girlified.moderation

import android.os.Build
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/** Extracts scrapable text from accessibility events and node trees. */
object AccessibilityTextExtractionHelper {

    val instagramPackages = setOf(
        "com.instagram.android",
        "com.instagram.lite",
    )

    fun isInstagramPackage(packageName: String?): Boolean {
        return packageName != null && instagramPackages.contains(packageName)
    }

    fun extractStringsFromEvent(event: AccessibilityEvent): List<String> {
        val beforeText = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            event.beforeText?.toString()
        } else {
            null
        }
        return extractStringsFromEventFields(
            textList = event.text,
            contentDescription = event.contentDescription?.toString(),
            beforeText = beforeText,
        )
    }

    fun extractStringsFromEventFields(
        textList: List<CharSequence?>?,
        contentDescription: String?,
        beforeText: String?,
    ): List<String> {
        val results = mutableListOf<String>()
        textList?.forEach { seq ->
            seq?.toString()?.takeIf { it.isNotBlank() }?.let(results::add)
        }
        contentDescription?.takeIf { it.isNotBlank() }?.let(results::add)
        beforeText?.takeIf { it.isNotBlank() }?.let(results::add)
        return results
    }

    fun extractStringsFromNode(node: AccessibilityNodeInfo, packageName: String): List<String> {
        val relaxVisibility = isInstagramPackage(packageName)
        if (!relaxVisibility && !node.isVisibleToUser) {
            return emptyList()
        }

        val results = mutableListOf<String>()
        node.text?.toString()?.takeIf { it.isNotBlank() }?.let(results::add)
        node.contentDescription?.toString()?.takeIf { it.isNotBlank() }?.let(results::add)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            node.hintText?.toString()?.takeIf { it.isNotBlank() }?.let(results::add)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            node.tooltipText?.toString()?.takeIf { it.isNotBlank() }?.let(results::add)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            node.stateDescription?.toString()?.takeIf { it.isNotBlank() }?.let(results::add)
        }

        return results
    }
}
