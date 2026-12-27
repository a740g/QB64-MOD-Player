'-----------------------------------------------------------------------------------------------------------------------
' ModArchive.org random module helpers
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST MODARCHIVE_RANDOM_URL = "https://modarchive.org/index.php?request=view_random"

''' @brief Extracts the direct module download URL from a ModArchive HTML page.
''' @param html Raw HTML content returned by modarchive.org.
''' @return Extracted download URL string, or empty string if not found.
DECLARE FUNCTION ModArchive_ExtractDownloadURL (html AS STRING) AS STRING
