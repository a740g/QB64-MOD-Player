'-----------------------------------------------------------------------------------------------------------------------
' MultiTracker Module (MTM) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a MultiTracker Module (MTM) from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer Binary string containing the MTM module data.
''' @return _TRUE if the module was successfully parsed, _FALSE otherwise.
DECLARE FUNCTION MTMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a MultiTracker Module (MTM) from a file on disk or URL.
''' @param player The MOD player instance.
''' @param fileName File path or URL to load.
''' @return _TRUE if the module was loaded, _FALSE otherwise.
DECLARE FUNCTION MTMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
