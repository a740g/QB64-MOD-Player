'-----------------------------------------------------------------------------------------------------------------------
' HSC-Tracker (HSC) Module Loader
' Supports 9-channel OPL2 HSC modules (128 instruments, 51-entry orderlist, up to 50 patterns, 18.2 Hz)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'../audio/MODPlayer.bi'

''' @brief Parses and loads an HSC-Tracker (.HSC) OPL2 module from a memory buffer.
''' Because HSC has no magic header, strict size/order/cell validation is enforced;
''' call this loader last in format detection.
''' @param player The MOD player instance.
''' @param buffer In-memory binary representation of the HSC file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION HSCLoader_LoadFromMemory (player AS MODPlayer, buffer AS STRING) AS _BYTE

''' @brief Loads an HSC-Tracker (.HSC) module from a disk file.
''' @param player The MOD player instance.
''' @param fileName Path to the module file.
''' @return _TRUE on success, _FALSE on failure.
DECLARE FUNCTION HSCLoader_LoadFromDisk (player AS MODPlayer, fileName AS STRING) AS _BYTE
