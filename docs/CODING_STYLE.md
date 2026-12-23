# QB64-PE Coding Style

These conventions apply throughout Space Shooter 2000, including the main program and all modules in `source/`.

## Language and runtime

- Target QB64-PE 4.8.1 or newer. Use the `qb64pe-wiki` MCP as the primary reference for language features, syntax and runtime behavior. Consult it when implementing or modifying QB64-PE functionality, and verify behavior with the supported compiler when necessary. Prefer modern QB64-PE features over legacy workarounds.
- Keep `OPTION _EXPLICIT` as the first BASIC statement in `SpaceShooter2k.bas`, after any version-check metacommands. Follow it with `OPTION BASE 1` and `'$STATIC` before declaring arrays or types. Declare every variable explicitly. Keep program-wide options in the main program.
- Use `AS <type>` for variables, parameters, type members and function return types. Group declarations with the same explicit type where this improves readability. Use unsuffixed application variable and procedure names. Reserve type suffixes in declarations for numeric `CONST` values.
- Use `_BYTE` for Boolean state and `_TRUE` and `_FALSE` for Boolean values.

### Arrays

- Specify both inclusive bounds using `lowerBound TO upperBound` for every dimension whenever declaring or resizing an array, including arrays inside a `TYPE`. Use the intended lower bound even with `OPTION BASE 1` in effect. Array parameters and procedure-level `SHARED` imports use empty parentheses because their storage is defined elsewhere.
- Declare fixed-size arrays with `DIM`. Use `REDIM` for the initial declaration and subsequent resizing of dynamic arrays. [DIM](https://qb64phoenix.com/qb64wiki/index.php/DIM), [REDIM](https://qb64phoenix.com/qb64wiki/index.php/REDIM).
- Fixed-size array fields in a `TYPE` are static by default and use ordinary field syntax without an unstable metacommand. Reserve `$UNSTABLE:TYPEFIELDS` for modules that declare dynamic array fields and put `_DYNAMIC` before the member name. Resize dynamic fields using `REDIM` with explicit bounds. [Static type fields](https://qb64phoenix.com/qb64wiki/index.php/STATIC_(type_field)), [dynamic type fields](https://qb64phoenix.com/qb64wiki/index.php/DYNAMIC_(type_field)).

```qb64
TYPE Example_FixedBuffer
    entries(0 TO 24) AS STRING * 10
END TYPE

DIM Example_Names(0 TO 24) AS STRING * 10
REDIM Example_Samples(1 TO 100) AS LONG
```

A module with a resizable array field uses the unstable feature explicitly.

```qb64
$UNSTABLE:TYPEFIELDS

TYPE Example_DynamicBuffer
    _DYNAMIC samples(1 TO 100) AS LONG
END TYPE

DIM Example_State AS Example_DynamicBuffer
REDIM Example_State.samples(1 TO 200)
```

## Names and namespaces

Use a consistent pseudo-namespace for each module. Separate the namespace from the identifier with a single underscore. The module's primary `TYPE` may use the namespace name alone. Prefix private module-level identifiers with two underscores.

| Identifier | Convention | Example |
| --- | --- | --- |
| Primary type | PascalCase namespace | `Player` |
| Other types | `Namespace_PascalCase` | `World_Entity` |
| Public procedures | `Namespace_PascalCase` | `Player_UpdateShip` |
| Public global variables | `Namespace_PascalCase` | `Player_State` |
| Public constants | `NAMESPACE_UPPER_SNAKE_CASE` | `PLAYER_MAX_SHIELDS` |
| Private types | `__Namespace_PascalCase` | `__World_Star` |
| Private procedures | `__Namespace_PascalCase` | `__World_CreateStar` |
| Private global variables | `__Namespace_PascalCase` | `__Menu_State` |
| Private constants | `__NAMESPACE_UPPER_SNAKE_CASE` | `__PLAYER_EXTRA_LIFE_SCORE` |
| Locals, parameters and type members | camelCase | `pixelWidth`, `shipRect` |

- Prefer descriptive verb-noun names for `SUB` and `FUNCTION` identifiers.
- Use the same spelling and capitalization at every declaration and reference. QB64-PE is case-insensitive, so names differing only in case still collide. Give types, procedures and globals distinct names.
- Respect QB64-PE's 40-character identifier limit, including namespace prefixes, separators and the private prefix.

### Reserved identifiers and compiler workarounds

Reserve all QB64-PE and QuickBASIC keywords for their language meanings. Check names case-insensitively, including the base names of suffix-bearing keywords such as `LEFT$` and `RIGHT$`. The rule applies to type names, type members, constants, globals, locals, parameters, procedures and labels, even when the current compiler accepts the identifier.

The following compiler issues currently require particular care.

- Reserved keywords can be accepted as `TYPE` member names. Choose descriptive alternatives such as `pixelWidth` and `starColor` to avoid `WIDTH` and `COLOR`. [QB64-PE issue #830](https://github.com/QB64-Phoenix-Edition/QB64pe/issues/830).
- Reserved keywords can be accepted as user-defined `TYPE` names. Apply the namespace convention and check each type name against the keyword list. [QB64-PE issue #781](https://github.com/QB64-Phoenix-Edition/QB64pe/issues/781).
- The QuickBASIC keywords `BYVAL`, `CDECL`, `LOCAL` and `CALLS` must also be reserved. Some of these currently escape the compiler's identifier checks. [QB64-PE issue #770](https://github.com/QB64-Phoenix-Edition/QB64pe/issues/770).

Keep these naming rules in place as the compiler fixes the issues. Check unfamiliar identifiers against the language's keyword list. [QB64-PE keyword reference](https://qb64phoenix.com/qb64wiki/index.php/Keyword_Reference_-_Alphabetical).

## Constants and types

`CONST` does not provide an `AS <type>` declaration form. Put the appropriate type suffix on every numeric constant definition. When a constant is defined as a numeric literal, put the matching suffix on the literal as well. For derived constants, choose operand types with sufficient range for intermediate calculations. Omit the `$` suffix on string constants because their type is unambiguous. Refer to all constants by their uppercase names without a suffix in ordinary expressions.

Prefer the compiler's predefined constants whenever they express the intended value, including `_ASC_NUL`, `_CHR_QUOTE`, `_INVALID_IMAGE`, `_SNDOPEN_FAILED`, `_SECS_IN_MIN` and `_UBYTE_MAX`. Use namespaced constants for game-specific values and define them from compiler constants when appropriate. [QB64-PE predefined constants](https://qb64phoenix.com/qb64wiki/index.php/Constants).

| Type | Suffix |
| --- | --- |
| `STRING` | Omit |
| `_BYTE` | `%%` |
| `_UNSIGNED _BYTE` | `~%%` |
| `INTEGER` | `%` |
| `_UNSIGNED INTEGER` | `~%` |
| `LONG` | `&` |
| `_UNSIGNED LONG` | `~&` |
| `_INTEGER64` | `&&` |
| `_UNSIGNED _INTEGER64` | `~&&` |
| `SINGLE` | `!` |
| `DOUBLE` | `#` |
| `_FLOAT` | `##` |

Choose the type by considering the value's meaning, range and use in the game. Use signed `LONG` for pixel dimensions, rectangle coordinates, scores and ordinary array indices. Use `SINGLE` for positions, velocities and other fractional movement values. Use `_UNSIGNED LONG` for packed 32-bit colors and match byte-sized states and frame counters to their corresponding fields. Match timing constants to the precision of their associated time representation. [QB64-PE data types](https://qb64phoenix.com/qb64wiki/index.php/Data_types).

```qb64
CONST PLAYER_SHIP_WIDTH& = 35&
CONST PLAYER_MAX_X_VELOCITY! = 3!
CONST PLAYER_STARTING_LIVES~%% = 3~%%
CONST GRAPHICS_FADE_FPS~% = 120~%
CONST ASSETS_TRANSPARENT_COLOR~& = _RGB32(208, 2, 178)
CONST __CONFIG_FILE_NAME = "config.ini"
CONST __LEVEL_MAP_SIZE& = __LEVEL_CAPTION_LENGTH + 2& * __LEVEL_SECTION_COUNT * __LEVEL_SLOTS_PER_SECTION
```

The constant type should agree with its callers and storage. For example, the starting lives constant matches the player's `_UNSIGNED _BYTE` field, while the maximum velocity matches the player's `SINGLE` velocity fields.

### Byte-wise string operations

- Read individual string bytes using `ASC(text, byteIndex)` and overwrite them using the `ASC(text, byteIndex) = characterCode` statement. These operations avoid constructing temporary one-byte strings. Use `ASC(text)` to read the first byte of a nonempty string. Keep `MID$`, `LEFT$` and `RIGHT$` for substring operations.
- Ensure byte indices are within `1 TO LEN(text)` before reading or writing. Use `_ANDALSO` or `_ORELSE` for short-circuiting bounds and empty-string checks where needed. Read each byte once when a loop performs several tests on it.
- Use compiler-provided `_ASC_*` constants for fixed character codes and `_CHR_*` constants for their one-byte string counterparts. When a required character has no predefined constant, declare a namespaced `CONST` using `ASC` or `CHR$` so the compiler evaluates the conversion at compile time. Use runtime conversions for values that vary during execution.

```qb64
CONST __INPUT_KEY_FRAME_RATE_UPPER& = ASC("F")
CONST __MENU_NAME_CURSOR = CHR$(179)

IF byteIndex >= 1 _ANDALSO byteIndex <= LEN(caption) THEN
    IF ASC(caption, byteIndex) = _ASC_NUL THEN ASC(caption, byteIndex) = _ASC_SPACE
END IF
```

See the [ASC reader](https://qb64phoenix.com/qb64wiki/index.php/ASC_(function)) and [ASC assignment](https://qb64phoenix.com/qb64wiki/index.php/ASC) references.

## State and variable scope

- Minimize global variables. Use explicitly typed parameters and local `DIM` variables where possible. Use local `STATIC` variables for state that belongs to one routine and must persist between calls.
- Group related values that multiple routines need into a namespaced `TYPE` and declare a single global instance. Keep private state in the module's `.bm` and public state required by other modules in its `.bi`.
- Declare global variables with ordinary `DIM`, `REDIM` or `COMMON`. Global declarations must omit the `SHARED` modifier, including the forms `DIM SHARED`, `REDIM SHARED` and `COMMON SHARED`.
- Inside each `SUB` or `FUNCTION`, import only the global variables directly used by that routine with `SHARED`. Place these declarations at the beginning of the routine, before its local declarations, and use the same explicit `AS <type>` as the global declaration. Use empty parentheses for an imported array, as in `SHARED Effects_PowerUps() AS Effects_PowerUp`.

This limits global visibility to the routines that need it and reduces identifier collisions. For example, the menu groups its private name-entry and high-score state into one record.

```qb64
TYPE __Menu_StateData
    playerName AS STRING
    nameBuffer AS STRING
    newHighScoreIndex AS _UNSIGNED _BYTE
    enterPressed AS _BYTE
    isEnteringName AS _BYTE
END TYPE

DIM __Menu_State AS __Menu_StateData

''' @brief Reports whether high-score name entry is active.
''' @return _TRUE during name entry, otherwise _FALSE.
FUNCTION Menu_IsEnteringName () AS _BYTE
    SHARED __Menu_State AS __Menu_StateData

    Menu_IsEnteringName = __Menu_State.isEnteringName
END FUNCTION
```

The variable scope syntax is documented in the [QB64-PE SHARED statement reference](https://qb64phoenix.com/qb64wiki/index.php/SHARED).

## Module organization and dependencies

Every pseudo-namespace has a matching `Namespace.bi` and `Namespace.bm` in `source/`.

| File | Contents |
| --- | --- |
| `.bi` | Public constants, types, global state, `DECLARE SUB` and `DECLARE FUNCTION` signatures, and other declarations needed by callers, including native library declarations. |
| `.bm` | All BASIC procedure implementations and private constants, types, global state and routines. |

- Start each file with its module header and copyright comments. Follow the header with a blank line, `$INCLUDEONCE` on a line by itself, and a blank line.
- In a `.bi`, include every other `.bi` required by its own declarations. In a `.bm`, include its matching `.bi` first, followed by the other directly required `.bi` files in alphabetical order. Declare direct dependencies even when another included header already makes them available. This gives the QB64-PE IDE the declarations it needs when opening individual files for linting and formatting.
- Keep implementation includes in `SpaceShooter2k.bas`, in alphabetical order and before the call to `Game_Run`. Use header includes for module-to-module dependencies. The main program should remain the entry point and hold program-wide configuration.
- Use relative `$INCLUDE` paths, resolved from the file containing the directive. For files in `source/`, include another module's header using its filename. Use forward slashes when crossing directories so the project works on Windows, Linux and macOS. `$INCLUDEONCE` prevents repeated declarations when dependencies overlap.
- Place required module-wide metacommands after the guard, before dependency includes. Supply `$COLOR:32` in `Graphics.bi` for the named colors used by dependent modules and use `$ASSERTS` in implementation files that contain `_ASSERT` checks. Keep `$CHECKING:OFF` limited to well-tested sections that require it and restore `$CHECKING:ON` immediately afterward.

For example, `Assets.bi` declares dependencies on `Level.bi` and `World.bi` for the shared level and entity template counts.

```qb64
' Assets - Public game image resources

$INCLUDEONCE

'$INCLUDE:'Level.bi'
'$INCLUDE:'World.bi'

' Public declarations follow.
```

Its implementation begins with its own header and the other headers used directly by the implementation.

```qb64
' Assets - Load and release game image resources

$INCLUDEONCE

$ASSERTS

'$INCLUDE:'Assets.bi'
'$INCLUDE:'Audio.bi'
'$INCLUDE:'Graphics.bi'
'$INCLUDE:'World.bi'

' Private declarations and implementations follow.
```

The metacommand and its behavior are documented in the [QB64-PE include guard reference](https://qb64phoenix.com/qb64wiki/index.php/%24INCLUDEONCE).

## Procedure documentation

Use Doxygen-style comments for every `SUB` and `FUNCTION`. Document public declarations in `.bi` files and their implementations in `.bm` files. Keep the public declaration and implementation comments consistent. Document private routines and native library functions as well. The convention follows [QB64-MOD-Player's File.bi](https://github.com/a740g/QB64-MOD-Player/blob/main/source/common/File.bi).

- Begin each documentation line with three apostrophes (`'''`) and a space.
- Start with `@brief` and describe the operation and its purpose.
- Add one `@param` for each parameter, in signature order, using its exact spelling. Describe the expected value, units, valid range and any mutation where relevant.
- For a `FUNCTION`, add `@return` to describe the result, including any error or sentinel values. A `SUB` uses `@brief` and applicable `@param` entries.
- Use `@note` for important side effects or ordering requirements when they help callers understand the contract.
- Put the comment block immediately above the declaration or implementation and separate adjacent routines with a blank line.

```qb64
''' @brief Generates a random integer within an inclusive range.
''' @param minimum Inclusive lower bound.
''' @param maximum Inclusive upper bound, greater than or equal to minimum.
''' @return A random integer between minimum and maximum.
DECLARE FUNCTION Math_GetRandomBetween (minimum AS LONG, maximum AS LONG) AS LONG

''' @brief Initializes the score threshold for the next extra life.
DECLARE SUB Player_Initialize ()
```

## Formatting and verification

- Follow the QB64-PE IDE's formatting conventions. Use uppercase BASIC keywords, four-space indentation, consistent identifier casing and readable spacing around operators. Keep comments focused on intent and behavior.
- Open individual `.bi` and `.bm` files in the IDE for formatting. The command-line formatter also supports individual files, for example `qb64pe -y source/Effects.bm -o scratch/Effects.bm`. Use `SpaceShooter2k.bas` for full-program syntax checking and compilation because it includes all procedure implementations.
- Write empty parameter lists as `()` in declarations and definitions of routines that take no arguments. Follow BASIC call syntax at call sites, using ordinary statement syntax for `SUB` calls and expression syntax for `FUNCTION` calls.
- Keep headers and implementations in sync and update direct dependencies and documentation when changing a routine signature or moving functionality between modules.
- Build the complete game with `make`. The Makefile enables compiler warnings and explicit declarations by default. Use `make clean` followed by `make` when a clean rebuild is needed. Exercise the affected gameplay or configuration paths after changes to types, state or calculations.

## Versioning

Follow Semantic Versioning for every feature or fix. Apply the highest applicable increment for a change containing several modifications. [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html).

- Increment the major version for incompatible changes, resetting the minor and patch versions to zero.
- Increment the minor version for backward-compatible features, resetting the patch version to zero.
- Increment the patch version for backward-compatible fixes and maintenance changes.
- Update both `$VERSIONINFO:FILEVERSION#` and `$VERSIONINFO:PRODUCTVERSION#` in `SpaceShooter2k.bas` to the same `major,minor,patch,0` tuple. The fourth component is the Windows resource build number. [QB64-PE version information](https://qb64phoenix.com/qb64wiki/index.php/%24VERSIONINFO).
- Manage the configuration-format version independently and increment it only when the stored format requires a version change.
