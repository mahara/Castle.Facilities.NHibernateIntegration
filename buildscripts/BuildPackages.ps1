#Requires -Version 7.0


# ================================
# ARCHITECTURAL FOUNDATIONS
# ================================
#
# -   Design Principles
#     Fundamental architectural rules.
#
# -   Common Behavior
#     Shared workflow and semantics across implementations.
#
# -   Implementation Parity
#     The .cmd and .ps1 implementations should exhibit the closest practical behavioral parity.
#     Differences are permitted only when required by the underlying shell or platform capabilities.
#
#
# ========================
# EXECUTION MODEL
# ========================
#
# This script builds, tests, and packages build units defined in build configuration.
#
# The main stages of execution are build configuration initialization,
# parameter resolution and validation,
# and execution of build, test, and package operations of all build units.
#
# Build configuration, or simply configuration, defines what operations are performed
# for all build units through their corresponding parameters.
#
# The Configuration Model describes this configuration using configuration-level vocabulary.
# The Configuration Execution Model represents the same configuration for execution
# using execution-level vocabulary.
#
# Resolution and validation establish valid execution inputs before execution begins.
#
#
# ========================
# CONFIGURATION MODEL
# ========================
#
# The Configuration Model describes the build configuration
# using configuration-level vocabulary.
#
# Configuration-level vocabulary consists of BUILD_* names,
# including BUILD_UNITS, BUILD_UNIT_PARAMETERS,
# BUILD_UNIT_PARAMETER, and *_PARAMETERS.
#
# The conceptual types describe the meaning of configuration elements
# and do not imply corresponding implementation types.
#
# The build configuration is organized around build units and their related parameters:
#
#     BUILD_UNITS
#
#     BUILD_UNIT_PARAMETERS
#         ├── <BUILD_UNIT>
#         │     └── <BUILD_UNIT_PARAMETER>
#         │           ├── BUILD_PARAMETERS
#         │           ├── TEST_PARAMETERS
#         │           ├── PACKAGE_PARAMETERS
#         │           └── PACKAGE_NEV_PARAMETERS
#         │
#         ├── <BUILD_UNIT>
#         │     └── <BUILD_UNIT_PARAMETER>
#         │           ├── BUILD_PARAMETERS
#         │           ├── TEST_PARAMETERS
#         │           ├── PACKAGE_PARAMETERS
#         │           └── PACKAGE_NEV_PARAMETERS
#         │
#         └── ...
#
#
# BUILD_UNITS defines the build units to process.
# BUILD_UNIT_PARAMETERS defines build unit parameters for all build units.
# Each BUILD_UNIT has exactly one BUILD_UNIT_PARAMETER.
#
# A BUILD_UNIT_PARAMETER defines the following parameter groups
# for the operations performed for that build unit:
# - BUILD_PARAMETERS
#   Parameters for building the build unit.
# - TEST_PARAMETERS
#   Parameters for testing the build unit.
# - PACKAGE_PARAMETERS
#   Parameters for packaging the build unit.
# - PACKAGE_NEV_PARAMETERS
#   Parameters for updating package dependency versions for the build unit.
#
#
# ================================
# CONFIGURATION EXECUTION MODEL
# ================================
#
# The Configuration Execution Model represents the same build configuration for execution.
# It is derived from the Configuration Model and uses execution-level vocabulary.
#
# Configuration Execution Model vocabulary consists of
# *ParameterSpecification and *Parameter types.
# Thus it represents parameters in build configuration in two forms:
# - *ParameterSpecification types represent the raw string-encoded form.
# - *Parameter types represent the strongly typed form.
#
# The Configuration Execution Model directly corresponds to the Configuration Model.
# A BuildUnit has exactly one BuildUnitParameterSpecification.
# A BuildUnitParameterSpecification represents the following parameter groups:
# BUILD_PARAMETERS, TEST_PARAMETERS, PACKAGE_PARAMETERS, and PACKAGE_NEV_PARAMETERS.
# BUILD_PARAMETERS, TEST_PARAMETERS, and PACKAGE_PARAMETERS are represented
# as arrays of BuildParameterSpecifications (BuildParameterSpecification[]).
# PACKAGE_NEV_PARAMETERS is represented as an array of strings (string[]).
#
# The following diagram illustrates the corresponding Configuration Execution Model representation
# of the Configuration Model defined in build configuration:
#
#     BUILD_UNITS                                     →   string[]
#
#     BUILD_UNIT_PARAMETERS                           →   BuildUnitParameterSpecification[]
#         └── <BUILD_UNIT>                            →   string
#               └── <BUILD_UNIT_PARAMETER>            →   BuildUnitParameterSpecification
#                     ├── BUILD_PARAMETERS            →   BuildParameterSpecification[]
#                     ├── TEST_PARAMETERS             →   BuildParameterSpecification[]
#                     ├── PACKAGE_PARAMETERS          →   BuildParameterSpecification[]
#                     └── PACKAGE_NEV_PARAMETERS      →   string[]
#
#
# ========================================
# CONFIGURATION MODEL DECOMPOSITION
# ========================================
#
# The Configuration Model is progressively decomposed
# into Configuration Execution Model representations for execution.
#
# The decomposition is also a staged derivation process:
# each Configuration Execution Model representation is derived
# from the preceding representation.
#
# Conversion is the process used to derive each subsequent representation
# when further decomposition is required.
#
# The Configuration Model is converted to the Configuration Execution Model first
# through the raw string-encoded form, and then through the strongly typed form as needed,
# before BuildUnit execution phases consume the resulting values.
#
# The decomposition and representation flow is:
#
#     Configuration Model
#             ↓
#     Configuration Execution Model (raw string-encoded form (*ParameterSpecification))
#             ↓
#     Configuration Execution Model (converted strongly typed form (*Parameter))
#             ↓
#     BuildUnit execution phases
#         ├── Invoke-Build
#         ├── Invoke-Test
#         └── Invoke-Package
#
#
# BUILD_UNIT_PARAMETERS is converted to BuildUnitParameterSpecification[]
# through Get-BuildUnitParameterSpecification for each BuildUnit.
#
# BuildUnitParameterSpecification (BUILD_UNIT_PARAMETER) parameter groups
# are first converted to their corresponding *ParameterSpecification representations.
# *ParameterSpecifications are then further converted to *Parameter representations as needed.
#
# Parameters containing InputFileName and Frameworks are represented
# as BuildParameterSpecification[] in the Configuration Execution Model,
# and are then converted to BuildParameter[] through ConvertTo-BuildParameters when needed,
# before being consumed by BuildUnit execution phases.
#
# Parameters containing only package ID prefix filters are represented
# as string[] in the Configuration Execution Model,
# and are then normalized through Normalize-StringCollection,
# before being consumed by BuildUnit execution phases.
#
# The following diagram illustrates the decomposition and representation flow
# of build configuration:
#
#     BUILD_UNIT_PARAMETERS                           →   BuildUnitParameterSpecification[]
#         │   Get-BuildUnitParameterSpecification
#         │
#         └── BuildUnitParameterSpecification
#               │
#               ├── BUILD_PARAMETERS                  →   BuildParameter[]
#               │         ConvertTo-BuildParameters
#               │
#               ├── TEST_PARAMETERS                   →   BuildParameter[]
#               │         ConvertTo-BuildParameters
#               │
#               ├── PACKAGE_PARAMETERS                →   BuildParameter[]
#               │         ConvertTo-BuildParameters
#               │
#               └── PACKAGE_NEV_PARAMETERS            →   string[]
#                         Normalize-StringCollection
#
#
# BuildUnit execution phases then consume the converted values above:
#
#     Invoke-Build
#         BuildParameter[]
#
#     Invoke-Test
#         BuildParameter[]
#
#     Invoke-Package
#         BuildParameter[]
#         string[]
#
#
# BUILD_PARAMETERS
# ----------------
# Representation:
#     BuildParameterSpecification[]
#
# Format:
#     InputFileName|FrameworksParameterSpecification
#
# Examples:
#     [SolutionName].slnx|net10.0;net9.0;net8.0;net48
#     [MSBuildProjectName].csproj|net10.0;net9.0;net8.0;net48
#
# Conversion:
#     BuildParameterSpecification[]
#         ↓
#     ConvertTo-BuildParameters
#         ↓
#     BuildParameter[]
#
#
# TEST_PARAMETERS
# ---------------
# Representation:
#     BuildParameterSpecification[]
#
# Format:
#     InputFileName|FrameworksParameterSpecification
#
# Examples:
#     [SolutionName].slnx|net10.0;net9.0;net8.0;net48
#     [MSBuildProjectName].dll|net10.0;net9.0;net8.0;net48
#     [MSBuildProjectName].csproj|net10.0;net9.0;net8.0;net48
#
# Conversion:
#     BuildParameterSpecification[]
#         ↓
#     ConvertTo-BuildParameters
#         ↓
#     BuildParameter[]
#
#
# PACKAGE_PARAMETERS
# ------------------
# Representation:
#     BuildParameterSpecification[]
#
# Format:
#     InputFileName|FrameworksParameterSpecification
#
# Examples:
#     [SolutionName].slnx|net10.0;net9.0;net8.0;net48
#     [MSBuildProjectName].csproj|net10.0;net9.0;net8.0;net48
#
# Conversion:
#     BuildParameterSpecification[]
#         ↓
#     ConvertTo-BuildParameters
#         ↓
#     BuildParameter[]
#
#
# PACKAGE_NEV_PARAMETERS
# ----------------------
# Representation:
#     string[]
#
# Format:
#     Package ID prefix filters
#
# Examples:
#     [MSBuildProjectName]
#
# Conversion:
#     No BuildParameter conversion is required.
#     Only normalization of string collection is performed through Normalize-StringCollection.
#
#
# ========================
# EXECUTION FLOW
# ========================
#
# The script resolves and validates its build configuration
# before executing operations for the defined BuildUnits.
#
# The execution flow is:
#
#     Build Packages
#         │
#         ├── Load build configuration
#         │
#         ├── Resolve command-line arguments
#         │
#         ├── Resolve parameters from the arguments
#         │
#         ├── Validate build-unit parameters from build configuration
#         │
#         └── Execute each BuildUnit
#               │
#               ├── Build
#               ├── Test
#               └── Package
#                     └── Update package dependency versions
#
#
# ================
# TERMINOLOGY
# ================
#
#     BUILD_UNITS (BuildUnits)
#     A collection of build units.
#     BuildUnits is both the Configuration Execution Model representation
#     and the collection name of BUILD_UNITS.
#
#     BUILD_UNIT (BuildUnit)
#     A single build unit derived from BUILD_UNITS/BuildUnits.
#     BuildUnit is the Configuration Execution Model representation of a BUILD_UNIT.
#
#     *ParameterSpecification
#     A Configuration Execution Model representation
#     of a *_PARAMETER from the Configuration Model in build configuration.
#
#     BUILD_UNIT_PARAMETERS (BuildUnitParameters/BuildUnitParameterSpecifications/BuildUnitParameterSpecification[])
#     A collection of BUILD_UNIT_PARAMETERs/BuildUnitParameterSpecifications of all build units.
#     BuildUnitParameters is the conceptual type of BUILD_UNIT_PARAMETERS.
#     BuildUnitParameterSpecifications is the collection name.
#     BuildUnitParameterSpecification[] is the implementation type.
#
#     BUILD_UNIT_PARAMETER (BuildUnitParameterSpecification)
#     A BUILD_UNIT_PARAMETER is a single build unit parameter
#     derived from BUILD_UNIT_PARAMETERS/BuildUnitParameters.
#     BuildUnitParameter is the conceptual type of BUILD_UNIT_PARAMETER.
#     A BuildUnitParameterSpecification is a Configuration Execution Model representation of a BUILD_UNIT_PARAMETER.
#     BUILD_UNIT_PARAMETER/BuildUnitParameterSpecification contains the following parameter groups:
#     BUILD_PARAMETERS, TEST_PARAMETERS, PACKAGE_PARAMETERS, and PACKAGE_NEV_PARAMETERS.
#
#     *_PARAMETERS
#     A collection of parameter groups belonging to a BUILD_UNIT_PARAMETER/BuildUnitParameterSpecification.
#
#     BuildParameterSpecification
#     A Configuration Execution Model representation of each element
#     of the following BUILD_UNIT_PARAMETER/BuildUnitParameterSpecification.*_PARAMETERS:
#     BUILD_PARAMETERS, TEST_PARAMETERS, and PACKAGE_PARAMETERS.
#     It defines an input file name and frameworks parameter specification (FrameworksParameterSpecification).
#
#     BuildParameter
#     A Configuration Execution Model representation of BuildParameterSpecification
#     containing an input file name and an array of FrameworkParameters/Frameworks (string[]).
#
#     FrameworksParameterSpecification
#     A Configuration Execution Model representation of a collection of target framework monikers (TFMs)
#     in a semicolon-separated string format (string).
#     For example: "net10.0;net9.0;net8.0;net48".
#
#     FrameworkParameters/Frameworks
#     A Configuration Execution Model representation of a collection of target framework monikers (TFMs)
#     derived from FrameworksParameterSpecification in a string array form (string[]).
#     FrameworkParameters is the conceptual type of FrameworksParameterSpecification.
#     Frameworks is the collection name.
#     For example: @("net10.0", "net9.0", "net8.0", "net48").
#
#     FrameworkParameter/Framework
#     A Configuration Execution Model representation of a single target framework moniker (TFM)
#     derived from FrameworksParameterSpecification in a string form (string).
#     For example: "net10.0".
#
#     exit code                         = script/subroutine result code.
#     $RemainingArguments               = all original command-line arguments.
#     array splatting invocation        = safe external command argument passing.
#     Join-Path                         = file/folder path composition.
#     [System.IO.Path] helpers          = file-name parsing.
#     Write-HostEx                      = conditional Write-Host (-ShouldWrite defaults to $true).
#
#
# ================
# OUTPUT LAYOUT
# ================
#
# Blank line rule:
# - 1 blank line separates distinct functions/operations, including
#   PACKAGE → its dependent 2-space-indented PACKAGE_NEV sub-step.
# - 0 blank lines separate repeated calls of the same function with different
#   parameters (BUILD_PARAMETERS, TEST_PARAMETERS, PACKAGE_PARAMETERS,
#   PACKAGE_NEV_PARAMETERS, and per-item "Frameworks:" diagnostics).
#
# Levels:
# - Outer wrapper: command line → first line of output (unconditional leading blank line;
#   emitted by outer BuildPackages.ps1, never by this inner script)
# - Level 0 (optional, --diagnostics): "Parameters:" → Build Unit (Write-HostEx -ShouldWrite)
# - Level 1: Build Unit ==== banner → Build phase
# - Level 2: Build → Test → Package → next Build Unit
# - Level 3: PACKAGE → PACKAGE_NEV (2-space indent)
#
# Known non-bug exceptions:
# - "dotnet build" and "dotnet pack" emit a blank line before "Build succeeded".
# - Under --diagnostics, child command blocks (Explicit.NuGet.Versions, nev.exe)
#   print at column 0 due to flat stdout (no scoped indentation).
#
# Display quoting:
# - Sentence-based messages always quote interpolated string values
#   so trailing punctuation (".") and value boundaries remain unambiguous.
# - Single quotes ('...') are used for identifiers, package ID prefixes,
#   and validated CLI flags (build unit names, '$ArgumentName', prefix filters).
# - Double quotes ("...") are used for file/folder paths, input file names,
#   raw/arbitrary CLI arguments, and framework specification strings
#   (NTFS allows "'" in path segments, while '"' is forbidden).
# - Mixed quote types within one sentence are valid when values differ in kind.
# - Key-value diagnostic lines print bare (Command file path, Working folder path,
#   scalar PARAMETER___* lines), except PARAMETER___FRAMEWORKS
#   and Available/Requested/Resolved frameworks, which keep "..."
#   so empty strings, whitespace, and semicolons remain visible,
#   and Command arguments, which uses conditional CommandLineToArgvW quoting
#   via Format-CommandArguments.
#
#
# ================
# EXIT CODES
# ================
# 0  = Build operations completed successfully.
# 1  = Missing required build infrastructure.
# 2  = Invalid command-line argument.
# 3  = Build units, build unit parameters, or build unit parameter's build parameters are not defined.
# 4  = Build input file name is not defined, or file path resolution failed.
# 5  = Build frameworks are not defined.
# 6  = dotnet build failed.
# 7  = Test input file name is not defined, or file path resolution failed.
# 8  = Test frameworks are not defined.
# 9  = dotnet test failed.
# 10 = Package input file name is not defined, or file path resolution failed.
# 11 = Package frameworks are not defined.
# 12 = dotnet pack failed.
# 13 = Explicit.NuGet.Versions build failed.
# 14 = Explicit.NuGet.Versions execution failed.



param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $RemainingArguments = @()
)

$ErrorActionPreference = 'Stop'



################################################################################
# Types
################################################################################


class BuildParameter {
    [string] $InputFileName

    [string[]] $Frameworks

    BuildParameter(
        [string] $InputFileName,

        [string[]] $Frameworks) {
        $this.InputFileName = $InputFileName
        $this.Frameworks = $Frameworks
    }

    [string] ToString() {
        return (
            '{0}|{1}' -f `
                ($this.InputFileName ?? ''),
                ($this.Frameworks -join ';')
        )
    }
}



################################################################################
# Workflow Operations
################################################################################


function Initialize-Arguments {
    param(
        [string[]] $Arguments = @()
    )

    $argumentIndex = 0

    while ($argumentIndex -lt $Arguments.Count) {
        $argument = [string] $Arguments[$argumentIndex]

        if ($argument -ieq '--no-build') {
            $script:ARGUMENT___RUN_BUILD = $false

            $argumentIndex++

            continue
        }

        if ($argument -ieq '--no-test') {
            $script:ARGUMENT___RUN_TEST = $false

            $argumentIndex++

            continue
        }

        if ($argument -ieq '--no-package') {
            $script:ARGUMENT___RUN_PACKAGE = $false

            $argumentIndex++

            continue
        }

        if ($argument -ieq '--version') {
            $script:ARGUMENT___VERSION = Resolve-ArgumentValue -ArgumentName $argument -ArgumentValue $Arguments[$argumentIndex + 1]

            $argumentIndex += 2

            continue
        }

        if ($argument -ieq '--configuration') {
            $script:ARGUMENT___CONFIGURATION = Resolve-ArgumentValue -ArgumentName $argument -ArgumentValue $Arguments[$argumentIndex + 1]

            $argumentIndex += 2

            continue
        }

        if ($argument -ieq '--framework') {
            $script:ARGUMENT___FRAMEWORKS = Resolve-ArgumentValue -ArgumentName $argument -ArgumentValue $Arguments[$argumentIndex + 1]

            $argumentIndex += 2

            continue
        }

        if ($argument -ieq '--disable-source-link') {
            $script:ARGUMENT___ENABLE_SOURCE_LINK = $false

            $argumentIndex++

            continue
        }

        if ($argument -ieq '--diagnostics') {
            $script:ARGUMENT___SHOW_DIAGNOSTICS = $true

            $argumentIndex++

            continue
        }

        Write-Host "Unknown argument `"$argument`"."
        Write-Host '  Supported arguments are --no-build, --no-test, --no-package, --version, --configuration, --framework, --disable-source-link, and --diagnostics.'
        Write-Host

        exit 2
    }
}

function Resolve-ArgumentValue {
    param(
        [Parameter(Mandatory)]
        [string] $ArgumentName,

        [AllowNull()]
        [string] $ArgumentValue
    )

    if ([string]::IsNullOrWhiteSpace($ArgumentValue)) {
        Write-Host "Missing value for '$ArgumentName'."
        Write-Host

        exit 2
    }

    if ($ArgumentValue.StartsWith('--', [System.StringComparison]::Ordinal)) {
        Write-Host "Missing value for '$ArgumentName'."
        Write-Host

        exit 2
    }

    return $ArgumentValue
}

function Initialize-Parameters {
    $script:PARAMETER___RUN_BUILD = $PARAMETER___RUN_BUILD___DEFAULT
    if (Test-HasValue $script:ARGUMENT___RUN_BUILD) {
        $script:PARAMETER___RUN_BUILD = $script:ARGUMENT___RUN_BUILD
    }

    $script:PARAMETER___RUN_TEST = $PARAMETER___RUN_TEST___DEFAULT
    if (Test-HasValue $script:ARGUMENT___RUN_TEST) {
        $script:PARAMETER___RUN_TEST = $script:ARGUMENT___RUN_TEST
    }

    $script:PARAMETER___RUN_PACKAGE = $PARAMETER___RUN_PACKAGE___DEFAULT
    if (Test-HasValue $script:ARGUMENT___RUN_PACKAGE) {
        $script:PARAMETER___RUN_PACKAGE = $script:ARGUMENT___RUN_PACKAGE
    }

    $script:PARAMETER___VERSION = $PARAMETER___VERSION___DEFAULT
    if (Test-HasValue $script:ARGUMENT___VERSION) {
        $script:PARAMETER___VERSION = $script:ARGUMENT___VERSION
    }

    $script:PARAMETER___CONFIGURATION = $PARAMETER___CONFIGURATION___DEFAULT
    if (Test-HasValue $script:ARGUMENT___CONFIGURATION) {
        $script:PARAMETER___CONFIGURATION = $script:ARGUMENT___CONFIGURATION
    }

    $script:PARAMETER___FRAMEWORKS = $PARAMETER___FRAMEWORKS___DEFAULT
    if (Test-HasValue $script:ARGUMENT___FRAMEWORKS) {
        $script:PARAMETER___FRAMEWORKS = $script:ARGUMENT___FRAMEWORKS
    }

    $script:PARAMETER___ENABLE_SOURCE_LINK = $PARAMETER___ENABLE_SOURCE_LINK___DEFAULT
    if (Test-HasValue $script:ARGUMENT___ENABLE_SOURCE_LINK) {
        $script:PARAMETER___ENABLE_SOURCE_LINK = $script:ARGUMENT___ENABLE_SOURCE_LINK
    }

    $script:PARAMETER___SHOW_DIAGNOSTICS = $PARAMETER___SHOW_DIAGNOSTICS___DEFAULT
    if (Test-HasValue $script:ARGUMENT___SHOW_DIAGNOSTICS) {
        $script:PARAMETER___SHOW_DIAGNOSTICS = $script:ARGUMENT___SHOW_DIAGNOSTICS
    }

    if ($script:PARAMETER___SHOW_DIAGNOSTICS) {
        Write-Host 'Parameters:'
        Write-Host "  PARAMETER___RUN_BUILD:            $script:PARAMETER___RUN_BUILD"
        Write-Host "  PARAMETER___RUN_TEST:             $script:PARAMETER___RUN_TEST"
        Write-Host "  PARAMETER___RUN_PACKAGE:          $script:PARAMETER___RUN_PACKAGE"
        Write-Host "  PARAMETER___VERSION:              $script:PARAMETER___VERSION"
        Write-Host "  PARAMETER___CONFIGURATION:        $script:PARAMETER___CONFIGURATION"
        Write-Host "  PARAMETER___FRAMEWORKS:           `"$script:PARAMETER___FRAMEWORKS`""
        Write-Host "  PARAMETER___ENABLE_SOURCE_LINK:   $script:PARAMETER___ENABLE_SOURCE_LINK"
        Write-Host "  PARAMETER___SHOW_DIAGNOSTICS:     $script:PARAMETER___SHOW_DIAGNOSTICS"
    }
}

function Validate-BuildUnitsParameters {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseApprovedVerbs',
        '',
        Justification = 'Validate accurately describes validating build units'' parameters from build configuration before execution; Test and Assert do not convey the same semantic intent.'
    )]

    param()

    if ($null -eq $BUILD_UNITS -or
        @($BUILD_UNITS).Count -eq 0) {

        Write-Host 'Build units must be defined.'
        Write-Host

        exit 3
    }

    foreach ($buildUnit in $BUILD_UNITS) {
        if ($null -eq $BUILD_UNIT_PARAMETERS -or
            -not $BUILD_UNIT_PARAMETERS.ContainsKey($buildUnit)) {

            Write-Host "Build unit '$buildUnit' is invalid because no build unit parameter is defined."
            Write-Host

            exit 3
        }

        $buildUnitParameterSpecification = Get-BuildUnitParameterSpecification $buildUnit

        if ($null -eq $buildUnitParameterSpecification.BUILD_PARAMETERS -or
            @($buildUnitParameterSpecification.BUILD_PARAMETERS).Count -eq 0) {

            Write-Host "Build unit '$buildUnit' is invalid because no build unit parameter's build parameters are defined."
            Write-Host

            exit 3
        }
    }
}

function Invoke-BuildUnit {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $BuildUnit
    )

    $buildUnitParameterSpecification = Get-BuildUnitParameterSpecification $BuildUnit

    Invoke-Build `
        -BuildUnit $BuildUnit `
        -BuildParameters @(
            ConvertTo-BuildParameters $buildUnitParameterSpecification.BUILD_PARAMETERS
        )

    Write-Host

    Invoke-Test `
        -BuildUnit $BuildUnit `
        -TestParameters @(
            ConvertTo-BuildParameters $buildUnitParameterSpecification.TEST_PARAMETERS
        )

    Write-Host

    Invoke-Package `
        -BuildUnit $BuildUnit `
        -PackageParameters @(
            ConvertTo-BuildParameters $buildUnitParameterSpecification.PACKAGE_PARAMETERS
        ) `
        -PackageNevParameters @(
            Normalize-StringCollection $buildUnitParameterSpecification.PACKAGE_NEV_PARAMETERS
        )

    Write-Host
}

function Invoke-Build {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $BuildUnit,

        [Parameter(Mandatory)]
        [ValidateNotNull()]
        [BuildParameter[]] $BuildParameters
    )

    if (-not $script:PARAMETER___RUN_BUILD) {
        Write-Host 'Skipping build operations because --no-build was specified.'

        return
    }

    $buildParameter_Index = 0

    foreach ($buildParameter in $BuildParameters) {
        $buildParameter_InputFileName = $buildParameter.InputFileName
        $buildParameter_Frameworks = $buildParameter.Frameworks

        if (-not (Test-HasValue $buildParameter_InputFileName)) {
            Write-Host "Build input file name is not defined for build unit '$BuildUnit' build parameter #$buildParameter_Index."
            Write-Host

            exit 4
        }

        if ($buildParameter_Frameworks.Count -eq 0) {
            Write-Host "Build input file `"$($buildParameter_InputFileName)`" does not define any frameworks."
            Write-Host

            exit 5
        }

        $buildParameter_InputFilePath = Resolve-BuildInputFilePath $buildParameter_InputFileName

        if (-not (Test-HasValue $buildParameter_InputFilePath)) {
            Write-Host "Build input file `"$($buildParameter_InputFileName)`" could not be resolved."
            Write-Host

            exit 4
        }

        if (Test-ParameterFrameworksAreDefault) {
            Write-Host '------------------------------------------------------------------------------------------------'
            Write-Host "Building `"$($buildParameter_InputFileName)`" ($script:PARAMETER___VERSION | $script:PARAMETER___CONFIGURATION | project-defined frameworks)..."
            Write-Host '------------------------------------------------------------------------------------------------'

            $dotnetCommandArguments = @(
                'build'
                $buildParameter_InputFilePath
                "--property:BUILD_VERSION=$script:PARAMETER___VERSION"
                '--configuration'
                $script:PARAMETER___CONFIGURATION
                "--property:ENABLE_SOURCE_LINK=$script:PARAMETER___ENABLE_SOURCE_LINK"
                '--property:GeneratePackageOnBuild=false'
            )

            Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -CommandFailureExitCode 6 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS
        }
        else {
            $frameworks = @(ConvertTo-Frameworks $script:PARAMETER___FRAMEWORKS)

            $resolvedFrameworks = @(Resolve-Frameworks -AvailableFrameworks $buildParameter_Frameworks -RequestedFrameworks $frameworks -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS)

            if ($resolvedFrameworks.Count -eq 0) {
                Write-Host "Skipping build operations for build input file `"$($buildParameter_InputFileName)`" because no defined frameworks match `"$script:PARAMETER___FRAMEWORKS`"."

                $buildParameter_Index++

                continue
            }

            foreach ($buildFramework in $resolvedFrameworks) {
                Write-Host '------------------------------------------------------------------------------------------------'
                Write-Host "Building `"$($buildParameter_InputFileName)`" ($script:PARAMETER___VERSION | $script:PARAMETER___CONFIGURATION | $buildFramework)..."
                Write-Host '------------------------------------------------------------------------------------------------'

                $dotnetCommandArguments = @(
                    'build'
                    $buildParameter_InputFilePath
                    "--property:BUILD_VERSION=$script:PARAMETER___VERSION"
                    '--configuration'
                    $script:PARAMETER___CONFIGURATION
                    '--framework'
                    $buildFramework
                    "--property:ENABLE_SOURCE_LINK=$script:PARAMETER___ENABLE_SOURCE_LINK"
                    '--property:GeneratePackageOnBuild=false'
                )

                Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -CommandFailureExitCode 6 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS
            }
        }

        $buildParameter_Index++
    }
}

function Invoke-Test {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $BuildUnit,

        [Parameter(Mandatory)]
        [ValidateNotNull()]
        [AllowEmptyCollection()]
        [BuildParameter[]] $TestParameters
    )

    if (-not $script:PARAMETER___RUN_TEST) {
        Write-Host 'Skipping test operations because --no-test was specified.'

        return
    }

    if ($TestParameters.Count -eq 0) {
        Write-Host "Skipping test operations because no test parameters are defined for build unit '$BuildUnit'."

        return
    }

    $script:ARTIFACTS___OUTPUT___CONFIGURATION___FOLDER_PATH = Join-Path -Path $ARTIFACTS___OUTPUT___FOLDER_PATH -ChildPath $script:PARAMETER___CONFIGURATION
    $script:ARTIFACTS___TEST_RESULTS___CONFIGURATION___FOLDER_PATH = Join-Path -Path $ARTIFACTS___TEST_RESULTS___FOLDER_PATH -ChildPath $script:PARAMETER___CONFIGURATION

    $testParameter_Index = 0

    foreach ($testParameter in $TestParameters) {
        $testParameter_InputFileName = $testParameter.InputFileName
        $testParameter_Frameworks = $testParameter.Frameworks

        if (-not (Test-HasValue $testParameter_InputFileName)) {
            Write-Host "Test input file name is not defined for build unit '$BuildUnit' test parameter #$testParameter_Index."
            Write-Host

            exit 7
        }

        if ($testParameter_Frameworks.Count -eq 0) {
            Write-Host "Test input file `"$($testParameter_InputFileName)`" does not define any frameworks."
            Write-Host

            exit 8
        }

        $testParameter_InputFileExtension = Get-FileExtension $testParameter_InputFileName
        $testParameter_InputFileNameWithoutExtension = Get-FileNameWithoutExtension $testParameter_InputFileName

        if (Test-ParameterFrameworksAreDefault) {
            $resolvedFrameworks = $testParameter_Frameworks
        }
        else {
            $frameworks = @(ConvertTo-Frameworks $script:PARAMETER___FRAMEWORKS)

            $resolvedFrameworks = @(Resolve-Frameworks -AvailableFrameworks $testParameter_Frameworks -RequestedFrameworks $frameworks -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS)

            if ($resolvedFrameworks.Count -eq 0) {
                Write-Host "Skipping test operations for test input file `"$($testParameter_InputFileName)`" because no defined frameworks match `"$script:PARAMETER___FRAMEWORKS`"."

                $testParameter_Index++

                continue
            }
        }

        foreach ($testFramework in $resolvedFrameworks) {
            $testInputFilePath = Resolve-TestInputFilePath $testParameter_InputFileName $testFramework

            if (-not (Test-HasValue $testInputFilePath)) {
                Write-Host "Test input file `"$($testParameter_InputFileName)`" could not be resolved."
                Write-Host

                exit 7
            }

            Write-Host '------------------------------------------------------------------------------------------------'
            Write-Host "Testing `"$($testParameter_InputFileName)`" ($script:PARAMETER___VERSION | $script:PARAMETER___CONFIGURATION | $testFramework)..."
            Write-Host '------------------------------------------------------------------------------------------------'

            $nunitLogger = "nunit;LogFileName=$($testParameter_InputFileNameWithoutExtension)_$($script:PARAMETER___VERSION)_$($script:PARAMETER___CONFIGURATION)_$($testFramework)_TestResults-NUnit.xml;format=nunit3"
            $liquidLogger = "liquid.md;LogFileName=$($testParameter_InputFileNameWithoutExtension)_$($script:PARAMETER___VERSION)_$($script:PARAMETER___CONFIGURATION)_$($testFramework)_TestResults-Liquid.md"

            if ($testParameter_InputFileExtension -ieq '.dll') {
                $dotnetCommandArguments = @(
                    'test'
                    $testInputFilePath
                    '--framework'
                    $testFramework
                    '--results-directory'
                    $script:ARTIFACTS___TEST_RESULTS___CONFIGURATION___FOLDER_PATH
                    '--logger'
                    $nunitLogger
                    '--logger'
                    $liquidLogger
                )
            }
            else {
                $dotnetCommandArguments = @(
                    'test'
                    $testInputFilePath
                    "--property:BUILD_VERSION=$script:PARAMETER___VERSION"
                    '--configuration'
                    $script:PARAMETER___CONFIGURATION
                    '--framework'
                    $testFramework
                    "--property:ENABLE_SOURCE_LINK=$script:PARAMETER___ENABLE_SOURCE_LINK"
                    '--property:GeneratePackageOnBuild=false'
                    '--results-directory'
                    $script:ARTIFACTS___TEST_RESULTS___CONFIGURATION___FOLDER_PATH
                    '--logger'
                    $nunitLogger
                    '--logger'
                    $liquidLogger
                )
            }

            Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -CommandFailureExitCode 9 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS
        }

        $testParameter_Index++
    }
}

function Invoke-Package {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $BuildUnit,

        [Parameter(Mandatory)]
        [ValidateNotNull()]
        [AllowEmptyCollection()]
        [BuildParameter[]] $PackageParameters,

        [Parameter(Mandatory)]
        [ValidateNotNull()]
        [AllowEmptyCollection()]
        [string[]] $PackageNevParameters
    )

    if (-not $script:PARAMETER___RUN_PACKAGE) {
        Write-Host 'Skipping package operations because --no-package was specified.'

        return
    }

    if ($PackageParameters.Count -eq 0) {
        Write-Host "Skipping package operations because no package parameters are defined for build unit '$BuildUnit'."

        return
    }

    $script:ARTIFACTS___PACKAGE_OUTPUT___CONFIGURATION___FOLDER_PATH = Join-Path -Path $ARTIFACTS___PACKAGE_OUTPUT___FOLDER_PATH -ChildPath $script:PARAMETER___CONFIGURATION

    $packageParameter_Index = 0

    $packageParameter_PackageOperationsPerformed = $false

    foreach ($packageParameter in $PackageParameters) {
        $packageParameter_InputFileName = $packageParameter.InputFileName
        $packageParameter_Frameworks = $packageParameter.Frameworks

        if (-not (Test-HasValue $packageParameter_InputFileName)) {
            Write-Host "Package input file name is not defined for build unit '$BuildUnit' package parameter #$packageParameter_Index."
            Write-Host

            exit 10
        }

        if ($packageParameter_Frameworks.Count -eq 0) {
            Write-Host "Package input file `"$($packageParameter_InputFileName)`" does not define any frameworks."
            Write-Host

            exit 11
        }

        $packageParameter_InputFilePath = Resolve-PackageInputFilePath $packageParameter_InputFileName

        if (-not (Test-HasValue $packageParameter_InputFilePath)) {
            Write-Host "Package input file `"$($packageParameter_InputFileName)`" could not be resolved."
            Write-Host

            exit 10
        }

        if (Test-ParameterFrameworksAreDefault) {
            Write-Host '------------------------------------------------------------------------------------------------'
            Write-Host "Packaging `"$($packageParameter_InputFileName)`" ($script:PARAMETER___VERSION | $script:PARAMETER___CONFIGURATION | project-defined frameworks)..."
            Write-Host '------------------------------------------------------------------------------------------------'

            if ($script:PARAMETER___RUN_BUILD) {
                $dotnetCommandArguments = @(
                    'pack'
                    $packageParameter_InputFilePath
                    "--property:BUILD_VERSION=$script:PARAMETER___VERSION"
                    '--configuration'
                    $script:PARAMETER___CONFIGURATION
                    '--no-build'
                )

                Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -CommandFailureExitCode 12 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS
            }
            else {
                $dotnetCommandArguments = @(
                    'pack'
                    $packageParameter_InputFilePath
                    "--property:BUILD_VERSION=$script:PARAMETER___VERSION"
                    '--configuration'
                    $script:PARAMETER___CONFIGURATION
                    "--property:ENABLE_SOURCE_LINK=$script:PARAMETER___ENABLE_SOURCE_LINK"
                    '--property:GeneratePackageOnBuild=false'
                )

                Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -CommandFailureExitCode 12 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS
            }

            $packageParameter_PackageOperationsPerformed = $true
        }
        else {
            $frameworks = @(ConvertTo-Frameworks $script:PARAMETER___FRAMEWORKS)

            $resolvedFrameworks = @(Resolve-Frameworks -AvailableFrameworks $packageParameter_Frameworks -RequestedFrameworks $frameworks -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS)

            if ($resolvedFrameworks.Count -eq 0) {
                Write-Host "Skipping package operations for package input file `"$($packageParameter_InputFileName)`" because no defined frameworks match `"$script:PARAMETER___FRAMEWORKS`"."

                $packageParameter_Index++

                continue
            }

            Write-Host '------------------------------------------------------------------------------------------------'
            Write-Host "Packaging `"$($packageParameter_InputFileName)`" ($script:PARAMETER___VERSION | $script:PARAMETER___CONFIGURATION | project-defined frameworks)..."
            Write-Host '------------------------------------------------------------------------------------------------'

            $dotnetCommandArguments = @(
                'pack'
                $packageParameter_InputFilePath
                "--property:BUILD_VERSION=$script:PARAMETER___VERSION"
                '--configuration'
                $script:PARAMETER___CONFIGURATION
                "--property:ENABLE_SOURCE_LINK=$script:PARAMETER___ENABLE_SOURCE_LINK"
                '--property:GeneratePackageOnBuild=false'
            )

            Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -CommandFailureExitCode 12 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS

            $packageParameter_PackageOperationsPerformed = $true
        }

        $packageParameter_Index++
    }

    Write-Host

    if (-not $packageParameter_PackageOperationsPerformed) {
        Write-Host "  Skipping package dependency version update operations because no package operations were performed for build unit '$BuildUnit'."

        return
    }

    if ($PackageNevParameters.Count -eq 0) {
        Write-Host "  Skipping package dependency version update operations because no such package parameters are defined for build unit '$BuildUnit'."

        return
    }

    $packageNevSolutionFilePathSegments = @(
        'tools'
        'Explicit.NuGet.Versions'
        'Explicit.NuGet.Versions.slnx'
    )

    $packageNevSolutionFilePath = Join-Path $WORKSPACE_FOLDER_PATH @packageNevSolutionFilePathSegments

    $dotnetCommandArguments = @(
        'build'
        $packageNevSolutionFilePath
        '--configuration'
        'Release'
    )

    Invoke-ExternalCommand -CommandFilePath 'dotnet' -CommandArguments $dotnetCommandArguments -SuppressCommandOutput -CommandFailureExitCode 13 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS

    foreach ($packageNevParameter in $PackageNevParameters) {
        $packageNevParameter_DependencyPackageIdPrefixFilter = $packageNevParameter.Trim().Trim('"')

        Write-Host '  ----------------------------------------------------------------------------------------------'
        Write-Host "  Updating package dependency versions for packages with package ID prefix '$packageNevParameter_DependencyPackageIdPrefixFilter' ($script:PARAMETER___VERSION | $script:PARAMETER___CONFIGURATION)..."
        Write-Host '  ----------------------------------------------------------------------------------------------'

        $packageNevExecutableFileName =
            if ($IsWindows) {
                'nev.exe'
            }
            else {
                'nev'
            }

        $packageNevCommandFilePathSegments = @(
            'tools'
            'nev'
            $packageNevExecutableFileName
        )

        $packageNevCommandFilePath = Join-Path $ARTIFACTS_FOLDER_PATH @packageNevCommandFilePathSegments

        $packageNevCommandArguments = @(
            $script:ARTIFACTS___PACKAGE_OUTPUT___CONFIGURATION___FOLDER_PATH
            $packageNevParameter_DependencyPackageIdPrefixFilter
        )

        Invoke-ExternalCommand -CommandFilePath $packageNevCommandFilePath -CommandArguments $packageNevCommandArguments -SuppressCommandOutput -CommandFailureExitCode 14 -ShowDiagnostics:$script:PARAMETER___SHOW_DIAGNOSTICS
    }
}

function Get-BuildUnits {
    return @($BUILD_UNITS)
}

function Get-BuildUnitParameterSpecification {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $BuildUnit
    )

    return $BUILD_UNIT_PARAMETERS[$BuildUnit]
}

function ConvertTo-BuildParameters {
    param(
        [AllowNull()]
        [string[]] $BuildParameterSpecifications
    )

    return @(
        foreach ($buildParameterSpecification in $BuildParameterSpecifications) {
            ConvertTo-BuildParameter $buildParameterSpecification
        }
    )
}

function ConvertTo-BuildParameter {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $BuildParameterSpecification
    )

    $parts = $BuildParameterSpecification -split '\|', 2

    return (
        [BuildParameter]::new(
            $(if ($parts.Count -gt 0) { $parts[0].Trim() } else { '' }),
            (ConvertTo-Frameworks $(if ($parts.Count -gt 1) { $parts[1] } else { $null }))
        )
    )
}

function ConvertTo-Frameworks {
    param(
        [AllowNull()]
        [string] $FrameworksParameterSpecification,

        [ValidateNotNullOrEmpty()]
        [string] $Separator = ';'
    )

    if ($null -eq $FrameworksParameterSpecification) {
        return @()
    }

    return @(
        Normalize-StringCollection (
            $FrameworksParameterSpecification.Split(
                $Separator,
                [StringSplitOptions]::RemoveEmptyEntries
            )
        )
    )
}

function Normalize-StringCollection {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseApprovedVerbs',
        '',
        Justification = 'Normalize describes canonicalizing a string collection and is clearer than available approved verbs.'
    )]

    param(
        [AllowNull()]
        [object] $Value
    )

    if ($null -eq $Value) {
        return @()
    }

    return @(
        foreach ($item in @($Value)) {
            $item = ([string] $item).Trim()

            if (-not [string]::IsNullOrWhiteSpace($item)) {
                $item
            }
        }
    )
}

function Resolve-BuildInputFilePath {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $InputFileName
    )

    $inputFileExtension = Get-FileExtension $InputFileName
    $inputFileNameWithoutExtension = Get-FileNameWithoutExtension $InputFileName

    if ($inputFileExtension -iin @('.slnx', '.sln')) {
        return Join-Path -Path $WORKSPACE_FOLDER_PATH -ChildPath $InputFileName
    }

    if ($inputFileExtension -iin @('.csproj', '.fsproj', '.vbproj')) {
        $inputFilePathSegments = @(
            $inputFileNameWithoutExtension
            $InputFileName
        )

        return Join-Path $SOURCE_CODE_FOLDER_PATH @inputFilePathSegments
    }

    Write-Host "  Unsupported build input file name `"$InputFileName`"."
    Write-Host '    Supported build input file extensions are .slnx, .sln, .csproj, .fsproj, and .vbproj.'

    return $null
}

function Resolve-TestInputFilePath {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $InputFileName,

        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $Framework
    )

    $inputFileExtension = Get-FileExtension $InputFileName
    $inputFileNameWithoutExtension = Get-FileNameWithoutExtension $InputFileName

    if ($inputFileExtension -ieq '.dll') {
        $inputFilePathSegments = @(
            $Framework
            $inputFileNameWithoutExtension
            $InputFileName
        )

        return Join-Path $script:ARTIFACTS___OUTPUT___CONFIGURATION___FOLDER_PATH @inputFilePathSegments
    }

    if ($inputFileExtension -iin @('.slnx', '.sln')) {
        return Join-Path -Path $WORKSPACE_FOLDER_PATH -ChildPath $InputFileName
    }

    if ($inputFileExtension -iin @('.csproj', '.fsproj', '.vbproj')) {
        $inputFilePathSegments = @(
            $inputFileNameWithoutExtension
            $InputFileName
        )

        return Join-Path $SOURCE_CODE_FOLDER_PATH @inputFilePathSegments
    }

    Write-Host "  Unsupported test input file name `"$InputFileName`"."
    Write-Host '    Supported test input file extensions are .dll, .slnx, .sln, .csproj, .fsproj, and .vbproj.'

    return $null
}

function Resolve-PackageInputFilePath {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $InputFileName
    )

    $inputFileExtension = Get-FileExtension $InputFileName
    $inputFileNameWithoutExtension = Get-FileNameWithoutExtension $InputFileName

    if ($inputFileExtension -iin @('.slnx', '.sln')) {
        return Join-Path -Path $WORKSPACE_FOLDER_PATH -ChildPath $InputFileName
    }

    if ($inputFileExtension -iin @('.csproj', '.fsproj', '.vbproj')) {
        $inputFilePathSegments = @(
            $inputFileNameWithoutExtension
            $InputFileName
        )

        return Join-Path $SOURCE_CODE_FOLDER_PATH @inputFilePathSegments
    }

    Write-Host "  Unsupported package input file name `"$InputFileName`"."
    Write-Host '    Supported package input file extensions are .slnx, .sln, .csproj, .fsproj, and .vbproj.'

    return $null
}

function Resolve-Frameworks {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNull()]
        [AllowEmptyCollection()]
        [string[]] $AvailableFrameworks,

        [Parameter(Mandatory)]
        [ValidateNotNull()]
        [AllowEmptyCollection()]
        [string[]] $RequestedFrameworks,

        [switch] $ShowDiagnostics
    )

    $resolvedFrameworks = New-Object System.Collections.Generic.List[string]
    $resolvedFrameworksDistinct = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($requestedFramework in $RequestedFrameworks) {
        $exactMatchFound = $false

        foreach ($availableFramework in $AvailableFrameworks) {
            if ([string]::Equals($availableFramework, $requestedFramework, [System.StringComparison]::OrdinalIgnoreCase)) {
                if ($resolvedFrameworksDistinct.Add($availableFramework)) {
                    $resolvedFrameworks.Add($availableFramework)
                }

                $exactMatchFound = $true
            }
        }

        if (-not $exactMatchFound) {
            foreach ($availableFramework in $AvailableFrameworks) {
                if ($availableFramework.StartsWith($requestedFramework, [System.StringComparison]::OrdinalIgnoreCase)) {
                    if ($resolvedFrameworksDistinct.Add($availableFramework)) {
                        $resolvedFrameworks.Add($availableFramework)
                    }
                }
            }
        }
    }

    if ($resolvedFrameworks.Count -eq 0) {
        Write-Host '  No matching frameworks found.'
        Write-Host "    Available frameworks:   `"$($AvailableFrameworks -join ';')`""
        Write-Host "    Requested frameworks:   `"$($RequestedFrameworks -join ';')`""
    }
    elseif ($ShowDiagnostics) {
        Write-Host '  Frameworks:'
        Write-Host "    Available frameworks:   `"$($AvailableFrameworks -join ';')`""
        Write-Host "    Requested frameworks:   `"$($RequestedFrameworks -join ';')`""
        Write-Host "    Resolved frameworks:    `"$($resolvedFrameworks -join ';')`""
    }

    return $resolvedFrameworks.ToArray()
}

function Test-ParameterFrameworksAreDefault {
    return $script:PARAMETER___FRAMEWORKS -ieq $PARAMETER___FRAMEWORKS___DEFAULT
}

function Invoke-ExternalCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $CommandFilePath,

        [ValidateNotNull()]
        [AllowEmptyCollection()]
        [string[]] $CommandArguments = @(),

        [switch] $SuppressCommandOutput,

        [Parameter(Mandatory)]
        [ValidateRange(1, 255)]
        [int] $CommandFailureExitCode,

        [switch] $ShowDiagnostics
    )

    $PSNativeCommandUseErrorActionPreference = $false

    try {
        $commandApplication = Get-Command -Name $CommandFilePath -CommandType Application -TotalCount 1 -ErrorAction Stop
    }
    catch {
        Write-Host "External command `"$CommandFilePath`" could not be resolved: $($_.Exception.Message)"
        Write-Host "  Working folder path:  $PWD"
        Write-Host

        exit $CommandFailureExitCode
    }

    if ($ShowDiagnostics) {
        Write-Host "Executing external command `"$CommandFilePath`"."
        Write-Host "  Command file path:    $($commandApplication.Source)"
        Write-Host "  Command arguments:    $(Format-CommandArguments $CommandArguments)"
        Write-Host "  Working folder path:  $PWD"
    }

    $stdoutFilePath = $null
    $stderrFilePath = $null

    $global:LASTEXITCODE = 0

    try {
        if ($SuppressCommandOutput) {
            $stdoutFilePath = [System.IO.Path]::GetTempFileName()
            $stderrFilePath = [System.IO.Path]::GetTempFileName()

            & $commandApplication.Source @CommandArguments 1>$stdoutFilePath 2>$stderrFilePath
        }
        else {
            & $commandApplication.Source @CommandArguments
        }
    }
    catch {
        Write-Host "External command `"$CommandFilePath`" failed to execute: $($_.Exception.Message)"
        Write-Host "  Command file path:    $($commandApplication.Source)"
        Write-Host "  Command arguments:    $(Format-CommandArguments $CommandArguments)"
        Write-Host "  Working folder path:  $PWD"
        Write-Host

        exit $CommandFailureExitCode
    }
    finally {
        $exitCode = $global:LASTEXITCODE

        if ($SuppressCommandOutput -and $exitCode -ne 0) {
            if ($null -ne $stdoutFilePath -and (Test-Path -LiteralPath $stdoutFilePath)) {
                $stdout = Get-Content -LiteralPath $stdoutFilePath -Raw
                if (-not [string]::IsNullOrEmpty($stdout)) {
                    Write-Host $stdout.TrimEnd()
                }
            }

            if ($null -ne $stderrFilePath -and (Test-Path -LiteralPath $stderrFilePath)) {
                $stderr = Get-Content -LiteralPath $stderrFilePath -Raw
                if (-not [string]::IsNullOrEmpty($stderr)) {
                    [Console]::Error.WriteLine($stderr.TrimEnd())
                }
            }
        }

        if ($null -ne $stdoutFilePath) {
            Remove-Item -LiteralPath $stdoutFilePath -Force -ErrorAction SilentlyContinue
        }

        if ($null -ne $stderrFilePath) {
            Remove-Item -LiteralPath $stderrFilePath -Force -ErrorAction SilentlyContinue
        }
    }

    if ($exitCode -ne 0) {
        Write-Host "External command `"$CommandFilePath`" failed with exit code $exitCode."
        Write-Host "  Command file path:    $($commandApplication.Source)"
        Write-Host "  Command arguments:    $(Format-CommandArguments $CommandArguments)"
        Write-Host "  Working folder path:  $PWD"
        Write-Host

        exit $CommandFailureExitCode
    }
}

function Get-FileName {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $FilePath
    )

    return [System.IO.Path]::GetFileName($FilePath)
}

function Get-FileNameWithoutExtension {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $FilePath
    )

    return [System.IO.Path]::GetFileNameWithoutExtension($FilePath)
}

function Get-FileExtension {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $FilePath
    )

    return [System.IO.Path]::GetExtension($FilePath)
}

function Test-HasValue {
    param(
        [AllowNull()]
        [object] $Value
    )

    if ($null -eq $Value) {
        return $false
    }

    if ($Value -is [string]) {
        return -not [string]::IsNullOrWhiteSpace($Value)
    }

    return $true
}

function Format-CommandArguments {
    param(
        [AllowEmptyCollection()]
        [string[]] $Arguments = @()
    )

    return (
        $Arguments | ForEach-Object {
            if ([string]::IsNullOrEmpty($_)) {
                '""'
            }
            elseif ($_ -notmatch '[\s"]') {
                $_
            }
            else {
                '"' + ([regex]::Replace($_, '(\\*)"', '$1$1\"') -replace '(\\*)$', '$1$1') + '"'
            }
        }
    ) -join ' '
}

# Writes to the host conditionally using -ShouldWrite.
# - When -ShouldWrite is omitted, defaults to $true (writes a blank line if no message arguments are passed).
# - When -ShouldWrite is $false, returns without calling Write-Host.
# - Removes ShouldWrite from $PSBoundParameters before splatting to Write-Host.
function Write-HostEx {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
        [object] $Object,

        [switch] $NoNewline,

        [object] $Separator,

        [System.ConsoleColor] $ForegroundColor,

        [System.ConsoleColor] $BackgroundColor,

        [bool] $ShouldWrite = $true
    )

    if (-not $ShouldWrite) {
        return
    }

    $null = $PSBoundParameters.Remove('ShouldWrite')

    Write-Host @PSBoundParameters
}



################################################################################
# Main
################################################################################


Initialize-Arguments $RemainingArguments

Initialize-Parameters

Validate-BuildUnitsParameters

Write-HostEx -ShouldWrite $script:PARAMETER___SHOW_DIAGNOSTICS

foreach ($BuildUnit in Get-BuildUnits) {
    Write-Host '================================================================================================'
    Write-Host "Build Unit '$BuildUnit'"
    Write-Host '================================================================================================'
    Write-Host

    Invoke-BuildUnit $BuildUnit
}


exit 0
