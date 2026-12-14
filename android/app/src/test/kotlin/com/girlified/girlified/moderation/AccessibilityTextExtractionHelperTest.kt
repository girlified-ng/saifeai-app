package com.girlified.girlified.moderation

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AccessibilityTextExtractionHelperTest {

  @Test
  fun extractStringsFromEventFields_mergesTextListAndDescriptions() {
    val result = AccessibilityTextExtractionHelper.extractStringsFromEventFields(
      textList = listOf("caption text", "  "),
      contentDescription = "Image of sunset",
      beforeText = "falling",
    )

    assertEquals(listOf("caption text", "Image of sunset", "falling"), result)
  }

  @Test
  fun extractStringsFromEventFields_skipsBlankValues() {
    val result = AccessibilityTextExtractionHelper.extractStringsFromEventFields(
      textList = listOf("", "   "),
      contentDescription = null,
      beforeText = null,
    )

    assertTrue(result.isEmpty())
  }

  @Test
  fun isInstagramPackage_matchesKnownPackages() {
    assertTrue(AccessibilityTextExtractionHelper.isInstagramPackage("com.instagram.android"))
    assertTrue(AccessibilityTextExtractionHelper.isInstagramPackage("com.instagram.lite"))
    assertFalse(AccessibilityTextExtractionHelper.isInstagramPackage("com.twitter.android"))
    assertFalse(AccessibilityTextExtractionHelper.isInstagramPackage(null))
  }
}
