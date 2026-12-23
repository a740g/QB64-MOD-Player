'-----------------------------------------------------------------------------------------------------------------------
' String related stuff
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

''' @brief Tokenizes a string into a dynamic string array using specified delimiters and quote characters.
''' @param text The input string to parse.
''' @param delims A string containing delimiter characters.
''' @param quoteChars A string containing opening and closing quote characters (or empty).
''' @param returnDelims If _TRUE, delimiters are also returned as elements in the tokens array.
''' @param tokens() Dynamic string array that receives the parsed tokens. The caller's lower bound is preserved.
''' @return The number of tokens parsed.
DECLARE FUNCTION String_Tokenize (text AS STRING, delims AS STRING, quoteChars AS STRING, returnDelims AS _BYTE, tokens() AS STRING) AS LONG

''' @brief Converts a C-style string (null-terminated) to a BASIC string.
''' @param s The C-style string to convert.
''' @return The converted BASIC string.
DECLARE FUNCTION String_ConvertToBStr (s AS STRING) AS STRING

''' @brief Converts a BASIC string to a C-style string (null-terminated).
''' @param s The BASIC string to convert.
''' @return The converted C-style string.
DECLARE FUNCTION String_ConvertToCStr (s AS STRING) AS STRING

''' @brief Cleans text of control characters and makes it printable.
''' @param text The input string to sanitize.
''' @return A string containing only printable characters with control characters replaced by spaces.
DECLARE FUNCTION String_MakePrintable (text AS STRING) AS STRING
