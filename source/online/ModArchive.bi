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

''' @brief Derives a clean display/save filename from a ModArchive download URL.
''' @param url Download URL string (e.g. https://api.modarchive.org/downloads.php?moduleid=12345#song.mod).
''' @return Sanitized filename string.
DECLARE FUNCTION ModArchive_GetDisplayName (url AS STRING) AS STRING

''' @brief Checks whether a URL's file extension matches a supported tracker format.
''' @param url Download URL string (typically ending with #filename.ext).
''' @return _TRUE if the extension is supported by MODPlayer loaders, _FALSE otherwise.
DECLARE FUNCTION ModArchive_IsSupportedURL (url AS STRING) AS _BYTE
