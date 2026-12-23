'-----------------------------------------------------------------------------------------------------------------------
' Memory-only file-like object
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

TYPE StringFile
    buffer AS STRING
    cursor AS _UNSIGNED _OFFSET
END TYPE

''' @brief Initializes a StringFile object with the given buffer.
''' @param stringFile StringFile object.
''' @param buffer The string buffer to initialize with.
DECLARE SUB StringFile_Create (stringFile AS StringFile, buffer AS STRING)

''' @brief Loads a file from disk into a StringFile object.
''' @param stringFile StringFile object.
''' @param fileName Name of the file to load.
''' @return _TRUE if the file was loaded successfully, _FALSE otherwise.
DECLARE FUNCTION StringFile_Load (stringFile AS StringFile, fileName AS STRING) AS _BYTE

''' @brief Saves the contents of a StringFile object to a file on disk.
''' @param stringFile StringFile object.
''' @param fileName Name of the file to save to.
''' @param overwrite If _FALSE and the file already exists, the file will not be overwritten.
''' @return _TRUE if the file was saved successfully, _FALSE otherwise.
DECLARE FUNCTION StringFile_Save (stringFile AS StringFile, fileName AS STRING, overwrite AS _BYTE) AS _BYTE

''' @brief Checks if the cursor is at the end of the file.
''' @param stringFile StringFile object.
''' @return _TRUE if at EOF, _FALSE otherwise.
DECLARE FUNCTION StringFile_IsEOF (stringFile AS StringFile) AS _BYTE

''' @brief Gets the size of the file in bytes.
''' @param stringFile StringFile object.
''' @return Size of the file in bytes.
DECLARE FUNCTION StringFile_GetSize (stringFile AS StringFile) AS _UNSIGNED _OFFSET

''' @brief Gets the current read/write cursor position.
''' @param stringFile StringFile object.
''' @return Current cursor position.
DECLARE FUNCTION StringFile_GetPosition (stringFile AS StringFile) AS _UNSIGNED _OFFSET

''' @brief Seeks to a position in the file.
''' @param stringFile StringFile object.
''' @param position Position to seek to.
DECLARE SUB StringFile_Seek (stringFile AS StringFile, position AS _UNSIGNED _OFFSET)

''' @brief Resizes the file to the new size.
''' @param stringFile StringFile object.
''' @param newSize New size of the file in bytes.
DECLARE SUB StringFile_Resize (stringFile AS StringFile, newSize AS _UNSIGNED _OFFSET)

''' @brief Reads a string of a given size from the file.
''' @param stringFile StringFile object.
''' @param size Number of bytes to read.
''' @return The string read from the file.
DECLARE FUNCTION StringFile_ReadString (stringFile AS StringFile, size AS _UNSIGNED _OFFSET) AS STRING

''' @brief Writes a string to the file.
''' @param stringFile StringFile object.
''' @param src The string to write.
DECLARE SUB StringFile_WriteString (stringFile AS StringFile, src AS STRING)

''' @brief Reads a byte from the file.
''' @param stringFile StringFile object.
''' @return The byte read from the file.
DECLARE FUNCTION StringFile_ReadByte (stringFile AS StringFile) AS _UNSIGNED _BYTE

''' @brief Writes a byte to the file.
''' @param stringFile StringFile object.
''' @param src The byte to write.
DECLARE SUB StringFile_WriteByte (stringFile AS StringFile, src AS _UNSIGNED _BYTE)

''' @brief Reads an integer from the file.
''' @param stringFile StringFile object.
''' @return The integer read from the file.
DECLARE FUNCTION StringFile_ReadInteger (stringFile AS StringFile) AS _UNSIGNED INTEGER

''' @brief Writes an integer to the file.
''' @param stringFile StringFile object.
''' @param src The integer to write.
DECLARE SUB StringFile_WriteInteger (stringFile AS StringFile, src AS _UNSIGNED INTEGER)

''' @brief Reads a long from the file.
''' @param stringFile StringFile object.
''' @return The long read from the file.
DECLARE FUNCTION StringFile_ReadLong (stringFile AS StringFile) AS _UNSIGNED LONG

''' @brief Writes a long to the file.
''' @param stringFile StringFile object.
''' @param src The long to write.
DECLARE SUB StringFile_WriteLong (stringFile AS StringFile, src AS _UNSIGNED LONG)

''' @brief Reads a single from the file.
''' @param stringFile StringFile object.
''' @return The single read from the file.
DECLARE FUNCTION StringFile_ReadSingle (stringFile AS StringFile) AS SINGLE

''' @brief Writes a single to the file.
''' @param stringFile StringFile object.
''' @param src The single to write.
DECLARE SUB StringFile_WriteSingle (stringFile AS StringFile, src AS SINGLE)

''' @brief Reads an integer64 from the file.
''' @param stringFile StringFile object.
''' @return The integer64 read from the file.
DECLARE FUNCTION StringFile_ReadInteger64 (stringFile AS StringFile) AS _UNSIGNED _INTEGER64

''' @brief Writes an integer64 to the file.
''' @param stringFile StringFile object.
''' @param src The integer64 to write.
DECLARE SUB StringFile_WriteInteger64 (stringFile AS StringFile, src AS _UNSIGNED _INTEGER64)

''' @brief Reads a double from the file.
''' @param stringFile StringFile object.
''' @return The double read from the file.
DECLARE FUNCTION StringFile_ReadDouble (stringFile AS StringFile) AS DOUBLE

''' @brief Writes a double to the file.
''' @param stringFile StringFile object.
''' @param src The double to write.
DECLARE SUB StringFile_WriteDouble (stringFile AS StringFile, src AS DOUBLE)

''' @brief Reads an _OFFSET from the file.
''' @param stringFile StringFile object.
''' @return The _OFFSET read from the file.
DECLARE FUNCTION StringFile_ReadOffset (stringFile AS StringFile) AS _UNSIGNED _OFFSET

''' @brief Writes an _OFFSET to the file.
''' @param stringFile StringFile object.
''' @param src The _OFFSET to write.
DECLARE SUB StringFile_WriteOffset (stringFile AS StringFile, src AS _UNSIGNED _OFFSET)
