'-----------------------------------------------------------------------------------------------------------------------
' Shared online module radio helpers
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST ONLINE_MAX_RETRIES& = 20&

''' @brief Decodes a percent-encoded URL string to plain text.
''' @param url Percent-encoded URL string.
''' @return Decoded URL string.
DECLARE FUNCTION Online_DecodeURL (url AS STRING) AS STRING

''' @brief Derives a clean, sanitized display/save filename from an online module URL.
''' @param url Download URL string (e.g. ModArchive #fragment URL or ModLand direct file URL).
''' @return Sanitized human-readable filename string.
DECLARE FUNCTION Online_GetDisplayName (url AS STRING) AS STRING

''' @brief Checks whether a URL's file extension matches a supported tracker format.
''' @param url Download URL string.
''' @return _TRUE if supported by MODPlayer loaders, _FALSE otherwise.
DECLARE FUNCTION Online_IsSupportedURL (url AS STRING) AS _BYTE
