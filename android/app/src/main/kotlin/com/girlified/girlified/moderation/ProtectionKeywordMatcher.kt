package com.girlified.girlified.moderation

/**
 * Matches screen text against the user's saved keyword list.
 * Mirrors Flutter [ProtectionKeywordStore] logic: word boundaries for single words,
 * literal contains for multi-word phrases. Returns the canonical keyword from the list.
 */
object ProtectionKeywordMatcher {

    fun findMatch(text: String, keywords: Collection<String>): String? {
        if (text.isBlank() || keywords.isEmpty()) return null

        val sortedKeywords = keywords
            .map { it.trim().lowercase() }
            .filter { it.isNotEmpty() }
            .sortedByDescending { it.length }

        for (keyword in sortedKeywords) {
            if (matchesKeyword(text, keyword)) {
                return keyword
            }
        }
        return null
    }

    private fun matchesKeyword(text: String, keyword: String): Boolean {
        return if (keyword.contains(' ')) {
            text.contains(keyword, ignoreCase = true)
        } else {
            val pattern = "\\b${Regex.escape(keyword)}\\b".toRegex(RegexOption.IGNORE_CASE)
            pattern.containsMatchIn(text)
        }
    }
}
