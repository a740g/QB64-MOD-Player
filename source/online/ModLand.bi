'-----------------------------------------------------------------------------------------------------------------------
' ModLand (ftp.modland.com) random module helpers and in-memory artist index cache
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/Asc.bi'
'$INCLUDE:'../common/File.bi'
'$INCLUDE:'Online.bi'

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
FUNCTION ModLand_GetFormatDir (idx AS LONG) AS STRING
    SELECT CASE idx
        CASE 1: ModLand_GetFormatDir = "Protracker/"
        CASE 2: ModLand_GetFormatDir = "Soundtracker/"
        CASE 3: ModLand_GetFormatDir = "Soundtracker%202.6/"
        CASE 4: ModLand_GetFormatDir = "Soundtracker%20Pro%20II/"
        CASE 5: ModLand_GetFormatDir = "FAC%20SoundTracker/"
        CASE 6: ModLand_GetFormatDir = "Startrekker%20AM/"
        CASE 7: ModLand_GetFormatDir = "Startrekker%20FLT8/"
        CASE 8: ModLand_GetFormatDir = "Screamtracker%202/"
        CASE 9: ModLand_GetFormatDir = "Screamtracker%203/"
        CASE 10: ModLand_GetFormatDir = "Multitracker/"
        CASE 11: ModLand_GetFormatDir = "Farandole%20Composer/"
        CASE 12: ModLand_GetFormatDir = "Composer%20669/"
        CASE 13: ModLand_GetFormatDir = "Unis%20669/"
        CASE 14: ModLand_GetFormatDir = "Ultratracker/"
        CASE 15: ModLand_GetFormatDir = "Digitrakker/"
        CASE 16: ModLand_GetFormatDir = "DSMI%20Compact/"
        CASE 17: ModLand_GetFormatDir = "Oktalyzer/"
        CASE 18: ModLand_GetFormatDir = "Polytracker/"
        CASE 19: ModLand_GetFormatDir = "Epic%20Megagames%20MASI/"
        CASE 20: ModLand_GetFormatDir = "Ad%20Lib/HSC%20AdLib%20Composer/"
        CASE 21: ModLand_GetFormatDir = "Ad%20Lib/AMusic/"
        CASE 22: ModLand_GetFormatDir = "Digital%20Sound%20Interface%20Kit%20RIFF/"
        CASE 23: ModLand_GetFormatDir = "Dynamic%20Studio%20Professional/"
        CASE 24: ModLand_GetFormatDir = "General%20DigiMusic/"
        CASE 25: ModLand_GetFormatDir = "SoundFX/"
        CASE 26: ModLand_GetFormatDir = "Ad%20Lib/Surprise%21%20AdLib%20Tracker/"
        CASE 27: ModLand_GetFormatDir = "Ad%20Lib/Surprise%21%20AdLib%20Tracker%202.0/"
    END SELECT
END FUNCTION

''' @brief Unescapes &amp; entities in an HTML attribute href value.
''' @param rawHref Raw extracted href substring.
''' @return Unescaped href string.
FUNCTION __ModLand_UnescapeAmp (rawHref AS STRING) AS STRING
    DIM s AS STRING: s = rawHref
    DIM ampPos AS LONG
    DO
        ampPos = INSTR(s, "&amp;")
        IF ampPos > 0 THEN
            s = LEFT$(s, ampPos) + MID$(s, ampPos + 5)
        END IF
    LOOP WHILE ampPos > 0
    __ModLand_UnescapeAmp = s
END FUNCTION

''' @brief Extracts directory or file href entries from an Apache autoindex HTML page.
''' @param html Raw HTML directory listing.
''' @param wantDirs _TRUE to extract subdirectory links ending with '/', _FALSE for file links.
''' @param outCount Output count of extracted entries.
''' @return LF-delimited list of relative href entries.
FUNCTION __ModLand_ExtractLinks (html AS STRING, wantDirs AS _BYTE, outCount AS LONG) AS STRING
    outCount = 0
    IF LEN(html) = 0 THEN EXIT FUNCTION

    DIM lowerHtml AS STRING: lowerHtml = LCASE$(html)
    DIM result AS STRING
    DIM posIdx AS LONG: posIdx = 1
    DIM htmlLen AS LONG: htmlLen = LEN(html)

    DO
        DIM attrPos AS LONG: attrPos = INSTR(posIdx, lowerHtml, "href=")
        IF attrPos = 0 THEN EXIT DO

        DIM valStart AS LONG: valStart = attrPos + 5
        IF valStart > htmlLen THEN EXIT DO

        DIM quoteChar AS _UNSIGNED _BYTE: quoteChar = ASC(html, valStart)
        DIM valEnd AS LONG
        IF quoteChar = _ASC_QUOTE _ORELSE quoteChar = 39 THEN
            valStart = valStart + 1
            valEnd = INSTR(valStart, html, CHR$(quoteChar))
            IF valEnd = 0 THEN valEnd = htmlLen + 1
            posIdx = valEnd + 1
        ELSE
            FOR valEnd = valStart TO htmlLen
                SELECT CASE ASC(html, valEnd)
                    CASE _ASC_SPACE, _ASC_GREATERTHAN, 13, 10, 9
                        EXIT FOR
                END SELECT
            NEXT valEnd
            posIdx = valEnd + 1
        END IF

        IF valEnd <= valStart THEN _CONTINUE

        DIM href AS STRING: href = __ModLand_UnescapeAmp(MID$(html, valStart, valEnd - valStart))
        IF LEN(href) = 0 THEN _CONTINUE

        ' Skip parent links, root-relative paths, query sort links, anchors, and external URLs
        DIM firstChar AS _UNSIGNED _BYTE: firstChar = ASC(href, 1)
        IF firstChar = _ASC_QUESTION _ORELSE firstChar = _ASC_FORWARDSLASH _ORELSE ASC(href, 1) = 35 THEN _CONTINUE
        IF href = "./" _ORELSE href = "../" THEN _CONTINUE
        IF INSTR(href, "://") > 0 THEN _CONTINUE
        IF INSTR(href, "?") > 0 THEN _CONTINUE
        IF INSTR(href, CHR$(10)) > 0 _ORELSE INSTR(href, CHR$(13)) > 0 THEN _CONTINUE

        DIM isDir AS _BYTE: isDir = (RIGHT$(href, 1) = "/")
        IF wantDirs THEN
            IF NOT isDir THEN _CONTINUE
        ELSE
            IF isDir THEN _CONTINUE
            ' Skip StarTrekker companion instrument files as standalone song candidates
            DIM extLow AS STRING: extLow = LCASE$(Pathname_GetFileExtension(href))
            IF extLow = ".nt" _ORELSE extLow = ".as" THEN _CONTINUE
        END IF

        IF outCount = 0 THEN
            result = href
        ELSE
            result = result + _STR_LF + href
        END IF
        outCount = outCount + 1
    LOOP

    __ModLand_ExtractLinks = result
END FUNCTION

''' @brief Extracts relative subdirectory href entries from a ModLand autoindex HTML page.
''' @param html Raw HTML directory listing.
''' @param outCount Output count of extracted directories.
''' @return LF-delimited list of directory href entries (each ending with '/').
FUNCTION ModLand_ExtractDirectoryLinks (html AS STRING, outCount AS LONG) AS STRING
    ModLand_ExtractDirectoryLinks = __ModLand_ExtractLinks(html, _TRUE, outCount)
END FUNCTION

''' @brief Extracts relative file href entries from a ModLand autoindex HTML page.
''' @param html Raw HTML directory listing.
''' @param outCount Output count of extracted files.
''' @return LF-delimited list of file href entries.
FUNCTION ModLand_ExtractFileLinks (html AS STRING, outCount AS LONG) AS STRING
    ModLand_ExtractFileLinks = __ModLand_ExtractLinks(html, _FALSE, outCount)
END FUNCTION

''' @brief Returns the 1-based entry from an LF-delimited link list.
''' @param listStr LF-delimited list string.
''' @param targetIdx 1-based entry index.
''' @return Entry string, or empty string if index is out of range.
FUNCTION ModLand_GetListEntry (listStr AS STRING, targetIdx AS LONG) AS STRING
    IF targetIdx < 1 _ORELSE LEN(listStr) = 0 THEN EXIT FUNCTION

    DIM curIdx AS LONG: curIdx = 1
    DIM startPos AS LONG: startPos = 1
    DIM totalLen AS LONG: totalLen = LEN(listStr)

    DO
        DIM lfPos AS LONG: lfPos = INSTR(startPos, listStr, _STR_LF)
        IF curIdx = targetIdx THEN
            IF lfPos = 0 THEN
                ModLand_GetListEntry = MID$(listStr, startPos)
            ELSE
                ModLand_GetListEntry = MID$(listStr, startPos, lfPos - startPos)
            END IF
            EXIT FUNCTION
        END IF
        IF lfPos = 0 THEN EXIT FUNCTION
        startPos = lfPos + 1
        IF startPos > totalLen THEN EXIT FUNCTION
        curIdx = curIdx + 1
    LOOP
END FUNCTION

''' @brief Checks whether a ModLand URL belongs to Startrekker AM and may have an accompanying .nt/.as instrument file.
''' @param url Module download URL.
''' @return _TRUE if URL is under Startrekker AM/, _FALSE otherwise.
FUNCTION ModLand_NeedsCompanion (url AS STRING) AS _BYTE
    DIM decoded AS STRING: decoded = LCASE$(_DECODEURL$(url))
    ModLand_NeedsCompanion = (INSTR(decoded, "/startrekker am/") > 0)
END FUNCTION

''' @brief Attempts to download a StarTrekker AM companion instrument file (.nt or .as) into memory.
''' @param modUrl Direct URL of the StarTrekker AM module.
''' @return Raw companion buffer bytes, or empty string if none is available.
FUNCTION ModLand_FetchCompanionBuffer (modUrl AS STRING) AS STRING
    DIM compBuf AS STRING
    compBuf = File_LoadFromURL(modUrl + ".nt")
    IF LEN(compBuf) > 0 THEN
        ModLand_FetchCompanionBuffer = compBuf
        EXIT FUNCTION
    END IF

    compBuf = File_LoadFromURL(modUrl + ".as")
    IF LEN(compBuf) > 0 THEN
        ModLand_FetchCompanionBuffer = compBuf
        EXIT FUNCTION
    END IF
END FUNCTION
