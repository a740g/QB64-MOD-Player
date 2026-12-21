'-----------------------------------------------------------------------------------------------------------------------
' ModArchive.org random module helpers
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/Asc.bi'
'$INCLUDE:'Online.bi'

CONST MODARCHIVE_RANDOM_URL = "https://modarchive.org/index.php?request=view_random"

''' @brief Extracts the direct module download URL from a ModArchive HTML page.
''' @param html Raw HTML content returned by modarchive.org.
''' @return Extracted download URL string, or empty string if not found.
FUNCTION ModArchive_ExtractDownloadURL (html AS STRING) AS STRING
    DIM bufPos AS LONG
    bufPos = INSTR(html, "https://api.modarchive.org/downloads.php?moduleid=")
    IF bufPos = 0 THEN
        bufPos = INSTR(html, "http://api.modarchive.org/downloads.php?moduleid=")
    END IF
    IF bufPos = 0 THEN EXIT FUNCTION

    DIM endPos AS LONG
    DIM htmlLen AS LONG: htmlLen = LEN(html)
    FOR endPos = bufPos TO htmlLen
        SELECT CASE ASC(html, endPos)
            CASE _ASC_QUOTE, 39, _ASC_LESSTHAN, _ASC_GREATERTHAN, _ASC_SPACE, 13, 10, 9
                EXIT FOR
        END SELECT
    NEXT endPos

    IF endPos <= bufPos THEN EXIT FUNCTION

    DIM url AS STRING: url = MID$(html, bufPos, endPos - bufPos)

    ' Unescape basic HTML ampersand entities if present
    DIM ampPos AS LONG
    DO
        ampPos = INSTR(url, "&amp;")
        IF ampPos > 0 THEN
            url = LEFT$(url, ampPos) + MID$(url, ampPos + 5)
        END IF
    LOOP WHILE ampPos > 0

    ModArchive_ExtractDownloadURL = url
END FUNCTION

''' @brief Derives a clean display/save filename from a ModArchive download URL.
''' @param url Download URL string (e.g. https://api.modarchive.org/downloads.php?moduleid=12345#song.mod).
''' @return Sanitized filename string.
FUNCTION ModArchive_GetDisplayName (url AS STRING) AS STRING
    ModArchive_GetDisplayName = Online_GetDisplayName(url)
END FUNCTION

''' @brief Checks whether a URL's file extension matches a supported tracker format.
''' @param url Download URL string (typically ending with #filename.ext).
''' @return _TRUE if the extension is supported by MODPlayer loaders, _FALSE otherwise.
FUNCTION ModArchive_IsSupportedURL (url AS STRING) AS _BYTE
    ModArchive_IsSupportedURL = Online_IsSupportedURL(url)
END FUNCTION
