'-----------------------------------------------------------------------------------------------------------------------
' Farandole Composer Module (FAR) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Farandole Composer (FAR) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the FAR file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION FARLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a Farandole Composer (FAR) module from a file on disk or URL.
''' @param player The MOD player instance.
''' @param fileName File path or URL to load.
''' @return _TRUE if the module was loaded, _FALSE otherwise.
DECLARE FUNCTION FARLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
