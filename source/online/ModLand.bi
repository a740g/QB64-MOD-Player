'-----------------------------------------------------------------------------------------------------------------------
' ModLand (ftp.modland.com) random module helpers and in-memory artist index cache
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST MODLAND_BASE_URL = "https://ftp.modland.com/pub/modules/"
CONST MODLAND_FORMAT_COUNT& = 27&

TYPE ModLandCache
    loaded(1 TO MODLAND_FORMAT_COUNT) AS _BYTE
    artistLinks(1 TO MODLAND_FORMAT_COUNT) AS STRING ' LF-delimited raw href directory entries
    artistCount(1 TO MODLAND_FORMAT_COUNT) AS LONG
END TYPE

''' @brief Returns the percent-encoded ModLand directory name for a 1-based supported format index.
''' @param idx 1-based index (1..MODLAND_FORMAT_COUNT).
''' @return Directory name ending with '/', or empty string if out of range.
DECLARE FUNCTION ModLand_GetFormatDir (idx AS LONG) AS STRING

''' @brief Extracts relative subdirectory href entries from a ModLand autoindex HTML page.
''' @param html Raw HTML directory listing.
''' @param outCount Output count of extracted directories.
''' @return LF-delimited list of directory href entries (each ending with '/').
DECLARE FUNCTION ModLand_ExtractDirectoryLinks (html AS STRING, outCount AS LONG) AS STRING

''' @brief Extracts relative file href entries from a ModLand autoindex HTML page.
''' @param html Raw HTML directory listing.
''' @param outCount Output count of extracted files.
''' @return LF-delimited list of file href entries.
DECLARE FUNCTION ModLand_ExtractFileLinks (html AS STRING, outCount AS LONG) AS STRING

''' @brief Returns the 1-based entry from an LF-delimited link list.
''' @param listStr LF-delimited list string.
''' @param targetIdx 1-based entry index.
''' @return Entry string, or empty string if index is out of range.
DECLARE FUNCTION ModLand_GetListEntry (listStr AS STRING, targetIdx AS LONG) AS STRING

''' @brief Checks whether a ModLand URL belongs to Startrekker AM and may have an accompanying .nt/.as instrument file.
''' @param url Module download URL.
''' @return _TRUE if URL is under Startrekker AM/, _FALSE otherwise.
DECLARE FUNCTION ModLand_NeedsCompanion (url AS STRING) AS _BYTE

''' @brief Attempts to download a StarTrekker AM companion instrument file (.nt or .as) into memory.
''' @param modUrl Direct URL of the StarTrekker AM module.
''' @return Raw companion buffer bytes, or empty string if none is available.
DECLARE FUNCTION ModLand_FetchCompanionBuffer (modUrl AS STRING) AS STRING
