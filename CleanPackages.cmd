@ECHO OFF


REM ================
REM OUTPUT LAYOUT
REM ================
REM Emits a single unconditional leading blank line before Build.Environment.cmd,
REM Build.Properties.cmd, and delete/error messages, matching outer BuildPackages.cmd.
REM
REM Display quoting:
REM - Follows the shared rule ('...' for identifiers/keys/flags, "..." for paths/CLI values).
REM   This wrapper emits only "..." file/folder paths.
REM
REM
REM ================
REM EXIT CODES
REM ================
REM 0  = Clean operations completed successfully.
REM 1  = Missing required build infrastructure.
REM 2  = Invalid command-line argument.
REM 3  = Failed to delete artifacts folder.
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

SET "BUILD_PROPERTIES_FILE_PATH=%~dp0%BUILD_PROPERTIES_FILE_NAME%"


IF NOT EXIST "%BUILD_PROPERTIES_FILE_PATH%" (
    ECHO Build properties file not found: "%BUILD_PROPERTIES_FILE_PATH%".
    ECHO.

    EXIT /B 1
)

@CALL "%BUILD_PROPERTIES_FILE_PATH%"

IF NOT DEFINED ARTIFACTS_FOLDER_PATH (
    ECHO Artifacts folder path must be defined.
    ECHO.

    EXIT /B 1
)


REM dotnet clean "%1" --configuration Debug
REM dotnet clean "%1" --configuration Release

IF EXIST "%ARTIFACTS_FOLDER_PATH%\." (
    ECHO Deleting "%ARTIFACTS_FOLDER_PATH%" folder...

    RMDIR "%ARTIFACTS_FOLDER_PATH%" /S /Q

    IF ERRORLEVEL 1 (
        ECHO Failed to delete "%ARTIFACTS_FOLDER_PATH%" folder.
        ECHO.

        EXIT /B 3
    )

    IF EXIST "%ARTIFACTS_FOLDER_PATH%\." (
        ECHO Failed to delete "%ARTIFACTS_FOLDER_PATH%" folder.
        ECHO.

        EXIT /B 3
    )

    ECHO.

    EXIT /B 0
)


EXIT /B 0
