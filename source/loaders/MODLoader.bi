'-----------------------------------------------------------------------------------------------------------------------
' ProTracker / SoundTracker / NoiseTracker / FastTracker (MOD) Loader
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads a ProTracker or compatible MOD module with optional companion AM synth data.
''' @param player The MOD player instance.
''' @param buffer Binary string containing the MOD module data.
''' @param companionBuffer Binary string containing companion data (.mod.nt / .as) or empty string.
''' @return _TRUE if the module was successfully parsed, _FALSE otherwise.
DECLARE FUNCTION MODLoader_LoadWithCompanion (player AS MODPlayer, buffer AS STRING, companionBuffer AS STRING) AS _BYTE

''' @brief Parses and loads a standard ProTracker or compatible MOD module from a memory buffer.
''' @param player The MOD player instance.
''' @param buffer Binary string containing the MOD module data.
''' @return _TRUE if the module was successfully parsed, _FALSE otherwise.
DECLARE FUNCTION MODLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads a ProTracker or compatible MOD module from a file on disk or URL, auto-detecting companion AM files.
''' @param player The MOD player instance.
''' @param fileName File path or URL to load.
''' @return _TRUE if the module was loaded, _FALSE otherwise.
DECLARE FUNCTION MODLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
