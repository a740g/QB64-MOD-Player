'-----------------------------------------------------------------------------------------------------------------------
' Advanced Music Format (AMF / DSMI / Asylum) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads an Advanced Music Format (.AMF / DSMI or Asylum) module from memory.
''' @param player The MOD player instance.
''' @param buffer The in-memory file content.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION AMFLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads an Advanced Music Format (.AMF) module from disk.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION AMFLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
