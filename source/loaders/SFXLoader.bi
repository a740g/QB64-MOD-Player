'-----------------------------------------------------------------------------------------------------------------------
' SoundFX v1.3 / v2.0 (SFX) Module Loader
' Supports 15-sample (v1.3) and 31-sample (v2.0) Amiga SoundFX modules with full effect translation
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a SoundFX v1.3 or v2.0 (.SFX) module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the SFX file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION SFXLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a SoundFX (.SFX) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION SFXLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
