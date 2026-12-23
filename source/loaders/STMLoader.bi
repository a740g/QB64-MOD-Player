'-----------------------------------------------------------------------------------------------------------------------
' Scream Tracker 2.x Module (STM) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a Scream Tracker 2.x (STM) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the STM file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION STMLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a Scream Tracker 2.x (STM) module from a file on disk or URL.
''' @param player The MOD player instance.
''' @param fileName File path or URL to load.
''' @return _TRUE if the module was loaded, _FALSE otherwise.
DECLARE FUNCTION STMLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
