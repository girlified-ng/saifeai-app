package com.girlified.girlified.moderation

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ProtectionKeywordMatcherTest {

  private val keywords = listOf(
    "kill",
    "hurt",
    "stalk",
    "bullying",
    "harassment",
    "throw shade",
    "kys",
  )

  @Test
  fun matchesSingleWordsCaseInsensitively() {
    assertEquals("kill", ProtectionKeywordMatcher.findMatch("I will kill you", keywords))
    assertEquals("hurt", ProtectionKeywordMatcher.findMatch("do not HURT me", keywords))
    assertEquals("bullying", ProtectionKeywordMatcher.findMatch("stop bullying me", keywords))
  }

  @Test
  fun matchesMultiWordPhrases() {
    assertEquals(
      "throw shade",
      ProtectionKeywordMatcher.findMatch("they always throw shade online", keywords),
    )
  }

  @Test
  fun returnsNullWhenKeywordListIsEmpty() {
    assertNull(ProtectionKeywordMatcher.findMatch("kill", emptyList()))
  }

  @Test
  fun returnsNullForSafeText() {
    assertNull(ProtectionKeywordMatcher.findMatch("Hello, have a nice day", keywords))
  }

  @Test
  fun doesNotFalsePositiveOnPosInsideOtherWords() {
    val posKeywords = listOf("pos")
    assertNull(ProtectionKeywordMatcher.findMatch("positive vibes only", posKeywords))
    assertNull(ProtectionKeywordMatcher.findMatch("compose a reply", posKeywords))
    assertEquals("pos", ProtectionKeywordMatcher.findMatch("POS", posKeywords))
  }

  @Test
  fun prefersLongerPhraseOverShorterWord() {
    val mixed = listOf("kill", "kill yourself")
    assertEquals("kill yourself", ProtectionKeywordMatcher.findMatch("I will kill yourself", mixed))
  }

  private val expandedKeywords = listOf(
    "catch a case",
    "parents are watching",
    "paw",
    "sneaky link",
    "stfu",
    "gaslighting",
    "sextortion",
    "minecraft myself",
    "kill yourself",
    "kill",
    "ana",
    "corn",
    "of",
  )

  @Test
  fun matchesExpandedHarassmentAndGroomingTerms() {
    assertEquals("stfu", ProtectionKeywordMatcher.findMatch("just stfu already", expandedKeywords))
    assertEquals(
      "catch a case",
      ProtectionKeywordMatcher.findMatch("he said catch a case online", expandedKeywords),
    )
    assertEquals(
      "parents are watching",
      ProtectionKeywordMatcher.findMatch("parents are watching so be careful", expandedKeywords),
    )
    assertEquals("paw", ProtectionKeywordMatcher.findMatch("code PAW means hide phone", expandedKeywords))
    assertEquals(
      "sneaky link",
      ProtectionKeywordMatcher.findMatch("it is a sneaky link situation", expandedKeywords),
    )
  }

  @Test
  fun matchesExpandedAbuseAndSelfHarmEvasions() {
    assertEquals(
      "gaslighting",
      ProtectionKeywordMatcher.findMatch("stop gaslighting me", expandedKeywords),
    )
    assertEquals(
      "sextortion",
      ProtectionKeywordMatcher.findMatch("this is sextortion", expandedKeywords),
    )
    assertEquals(
      "minecraft myself",
      ProtectionKeywordMatcher.findMatch("gonna minecraft myself tonight", expandedKeywords),
    )
  }

  @Test
  fun avoidsCommonFalsePositivesForShortKeywords() {
    assertNull(ProtectionKeywordMatcher.findMatch("banana smoothie", expandedKeywords))
    assertEquals("corn", ProtectionKeywordMatcher.findMatch("corn on the cob", expandedKeywords))
    assertNull(ProtectionKeywordMatcher.findMatch("accountant job posting", expandedKeywords))
  }
}
