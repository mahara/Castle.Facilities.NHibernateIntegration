@ECHO OFF


REM ================
REM OUTPUT LAYOUT
REM ================
REM Emits the single unconditional leading blank line before Build.Environment.cmd,
REM Build.Properties.cmd, and inner BuildPackages.cmd output (so the inner script emits no leading blank line).
REM
REM Display quoting:
REM - Follows the shared rule ('...' for identifiers/keys/flags, "..." for paths/CLI values).
REM   This wrapper emits only "..." file/folder paths.
REM
REM
REM ================
REM EXIT CODES
REM ================
REM 0  = Build operations completed successfully.
REM 1  = Missing required build infrastructure.
REM 2  = Invalid command-line argument.
REM >2 = Build operation failure propagated from inner BuildPackages.cmd.
REM 99 = Failed to ensure a clean build environment.



REM ================================================================================
REM Main
REM ================================================================================


ECHO.


SET "BUILD_ENVIRONMENT_FILE_NAME=Build.Environment.cmd"

SET "BUILD_ENVIRONMENT_FILE_PATH=%~dp0%BUILD_ENVIRONMENT_FILE_NAME%"


IF NOT EXIST "%BUILD_ENVIRONMENT_FILE_PATH%" (
    ECHO Build environment file not found: "%BUILD_ENVIRONMENT_FILE_PATH%".
    ECHO.

    SET "BUILD_ENVIRONMENT_FILE_NAME="
    SET "BUILD_ENVIRONMENT_FILE_PATH="

    EXIT /B 1
)

@CALL "%BUILD_ENVIRONMENT_FILE_PATH%"

IF ERRORLEVEL 1 (
    ECHO Failed to ensure a clean build environment before execution.
    ECHO.

    SET "BUILD_ENVIRONMENT_FILE_NAME="
    SET "BUILD_ENVIRONMENT_FILE_PATH="

    EXIT /B 99
)

SET "BUILD_ENVIRONMENT_FILE_NAME="
SET "BUILD_ENVIRONMENT_FILE_PATH="


SETLOCAL


REM ================================================================================
REM Initialize Build Properties
REM
REM Build.Properties.cmd defines build infrastructure environment variables
REM required by the build execution workflow.
REM
REM CMD batch execution does not create an isolated environment scope by default.
REM Variables modified during batch execution remain in the current CMD environment
REM and can affect subsequent script executions.
REM
REM SETLOCAL establishes the environment lifetime boundary
REM before Build.Properties.cmd execution.
REM All environment changes performed after SETLOCAL
REM are scoped to this batch execution scope
REM and are automatically reverted when the local scope is ended.
REM
REM Build.Environment.cmd ensures that no owned build environment variables exist
REM before entering the local execution scope.
REM ================================================================================


SET "BUILD_PROPERTIES_FILE_NAME=Build.Properties.cmd"
SET "BUILD_PACKAGES_FILE_NAME=BuildPackages.cmd"

SET "BUILD_PROPERTIES_FILE_PATH=%~dp0%BUILD_PROPERTIES_FILE_NAME%"


IF NOT EXIST "%BUILD_PROPERTIES_FILE_PATH%" (
    ECHO Build properties file not found: "%BUILD_PROPERTIES_FILE_PATH%".
    ECHO.

    EXIT /B 1
)

@CALL "%BUILD_PROPERTIES_FILE_PATH%"

IF NOT DEFINED BUILD_CONFIGURATION_FOLDER_PATH (
    ECHO Build configuration folder path must be defined.
    ECHO.

    EXIT /B 1
)

IF NOT EXIST "%BUILD_CONFIGURATION_FOLDER_PATH%\." (
    ECHO Build configuration folder not found: "%BUILD_CONFIGURATION_FOLDER_PATH%".
    ECHO.

    EXIT /B 1
)

IF NOT DEFINED ARTIFACTS_FOLDER_PATH (
    ECHO Artifacts folder path must be defined.
    ECHO.

    EXIT /B 1
)


IF NOT EXIST "%BUILD_CONFIGURATION_FOLDER_PATH%\%BUILD_PACKAGES_FILE_NAME%" (
    ECHO Build infrastructure file not found: "%BUILD_CONFIGURATION_FOLDER_PATH%\%BUILD_PACKAGES_FILE_NAME%".
    ECHO.

    EXIT /B 1
)

@CALL "%BUILD_CONFIGURATION_FOLDER_PATH%\%BUILD_PACKAGES_FILE_NAME%" %*

EXIT /B %ERRORLEVEL%


EXIT /B 0
