'-----------------------------------------------------------------------------------------------------------------------
' Shared online module radio helpers
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../common/Pathname.bi'

CONST ONLINE_MAX_RETRIES& = 20&

''' @brief Decodes a percent-encoded URL string to plain text.
''' @param url Percent-encoded URL string.
''' @return Decoded URL string.
FUNCTION Online_DecodeURL (url AS STRING) AS STRING
    Online_DecodeURL = _DECODEURL$(url)
END FUNCTION

''' @brief Derives a clean, sanitized display/save filename from an online module URL.
''' @param url Download URL string (e.g. ModArchive #fragment URL or ModLand direct file URL).
''' @return Sanitized human-readable filename string.
FUNCTION Online_GetDisplayName (url AS STRING) AS STRING
    DIM hashPos AS LONG: hashPos = _INSTRREV(url, "#")
    IF hashPos > 0 _ANDALSO hashPos < LEN(url) THEN
        Online_GetDisplayName = Pathname_Sanitize(_DECODEURL$(MID$(url, hashPos + 1)))
        EXIT FUNCTION
    END IF

    DIM fileName AS STRING: fileName = Pathname_GetFileName(url)
    Online_GetDisplayName = Pathname_Sanitize(_DECODEURL$(MID$(fileName, INSTR(fileName, "=") + 1)))
END FUNCTION

''' @brief Checks whether a URL's file extension matches a supported tracker format.
''' @param url Download URL string.
''' @return _TRUE if supported by MODPlayer loaders, _FALSE otherwise.
FUNCTION Online_IsSupportedURL (url AS STRING) AS _BYTE
    DIM ext AS STRING: ext = LCASE$(Pathname_GetFileExtension(url))
    SELECT CASE ext
        CASE ".mod", ".mtm", ".s3m", ".far", ".stm", ".669", ".rad", ".ult", ".mdl", ".amf", ".stk", ".m15", ".stx", ".okt", ".okta", ".dsm", ".ptm", ".hsc", ".amd", ".gdm", ".psm", ".st26", ".ice", ".wow", ".sfx", ".sa2", ".sat"
            Online_IsSupportedURL = _TRUE
    END SELECT
END FUNCTION
