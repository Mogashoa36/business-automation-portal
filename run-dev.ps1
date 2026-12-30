#requires -Version 5.1
<#
.SYNOPSIS
    Bizflow Technologies - local development launcher.

.DESCRIPTION
    Starts the Spring Boot backend and the Angular development server together,
    each in its own PowerShell window, and prints the URLs to open.

    The actual start commands live in scripts\start-backend.cmd and
    scripts\start-frontend.cmd so the launch logic stays in one place. This
    launcher only validates the toolchain and the project layout, then opens the
    two windows. Stop both again with scripts\stop-all.cmd, or simply close the
    two windows.

    Backend : http://localhost:8080/api   (embedded H2, no PostgreSQL needed)
    Frontend: http://localhost:4200

.NOTES
    Runs from any current directory; the project root is resolved from this
    script's own location ($PSScriptRoot).

.EXAMPLE
    .\run-dev.ps1
#>
[CmdletBinding()]
param(
    # Do not warn when ports 8080 / 4200 are already in use.
    [switch]$SkipPortCheck
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# --- Resolve the project root from this script's own location ---------------
# Works no matter which directory the terminal is currently in.
$ProjectRoot = $PSScriptRoot

$BackendPath      = Join-Path $ProjectRoot 'backend'
$FrontendPath     = Join-Path $ProjectRoot 'frontend\business-automation-portal'
$ScriptsPath      = Join-Path $ProjectRoot 'scripts'
$MavenWrapper     = Join-Path $BackendPath 'mvnw.cmd'
$StartBackendCmd  = Join-Path $ScriptsPath 'start-backend.cmd'
$StartFrontendCmd = Join-Path $ScriptsPath 'start-frontend.cmd'

$BackendPort      = 8080
$FrontendPort     = 4200
$BackendUrl       = "http://localhost:$BackendPort/api"
$FrontendUrl      = "http://localhost:$FrontendPort"

$TitleBackend     = 'Business Automation - Backend'
$TitleFrontend    = 'Business Automation - Frontend'

function Write-Ok {
    param([string]$Message)
    Write-Host "[OK]    $Message" -ForegroundColor Green
}

function Write-Fail {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
    exit 1
}

function Test-PortListening {
    param([int]$Port)
    return [bool](Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
}

function Assert-Tool {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$VersionArgs = '--version'
    )
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        Write-Fail "$Name was not found on PATH. Install it and reopen the terminal."
    }
    # Native commands such as "java -version" write to stderr. Under
    # $ErrorActionPreference = 'Stop' that would abort the launcher, so the
    # version probe runs with a relaxed preference and is fully guarded.
    $prevPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $version = ''
    try {
        $version = (& $Name $VersionArgs 2>&1 | Select-Object -First 1)
    }
    catch {
        $version = ''
    }
    finally {
        $ErrorActionPreference = $prevPreference
    }
    Write-Ok ("{0,-5} {1}" -f $Name, ($version -replace '\s+', ' ').Trim())
}

# --- Banner ----------------------------------------------------------------
Write-Host ''
Write-Host '========================================'
Write-Host ' Bizflow Technologies - Development Env'
Write-Host '========================================'
Write-Host ''
Write-Host "[INFO] Project root : $ProjectRoot"
Write-Host "[INFO] Backend      : $BackendPath  (Spring Boot, port $BackendPort)"
Write-Host "[INFO] Frontend     : $FrontendPath  (Angular, port $FrontendPort)"
Write-Host ''

# --- Validate directories --------------------------------------------------
if (-not (Test-Path -LiteralPath $BackendPath))       { Write-Fail "Backend directory not found: $BackendPath" }
if (-not (Test-Path -LiteralPath $FrontendPath))      { Write-Fail "Frontend directory not found: $FrontendPath" }
if (-not (Test-Path -LiteralPath $MavenWrapper))      { Write-Fail "Maven wrapper not found: $MavenWrapper" }
if (-not (Test-Path -LiteralPath $StartBackendCmd))   { Write-Fail "Start script not found: $StartBackendCmd" }
if (-not (Test-Path -LiteralPath $StartFrontendCmd))  { Write-Fail "Start script not found: $StartFrontendCmd" }

# --- Validate prerequisites ------------------------------------------------
Write-Host '[CHECK] Prerequisites'
Assert-Tool -Name 'java' -VersionArgs '-version'
Assert-Tool -Name 'node'
Assert-Tool -Name 'npm'
# Global Maven is not required: the project ships its own wrapper.
Write-Ok ('mvnw   using the project Maven wrapper ({0})' -f (Split-Path -Leaf $MavenWrapper))
Write-Host ''

# --- Optional port pre-flight ---------------------------------------------
if (-not $SkipPortCheck) {
    foreach ($p in @($BackendPort, $FrontendPort)) {
        if (Test-PortListening -Port $p) {
            Write-Host "[WARN] Port $p is already in use. Run scripts\stop-all.cmd first, or the new process may fail to bind." -ForegroundColor Yellow
        }
    }
    Write-Host ''
}

# --- Launch the two services in separate, titled windows -------------------
Write-Host "[START] Spring Boot backend -> new window '$TitleBackend'"
Start-Process -FilePath 'powershell.exe' -ArgumentList @(
    '-NoExit', '-NoProfile', '-Command',
    "`$host.UI.RawUI.WindowTitle = '$TitleBackend'; & '$StartBackendCmd'"
)

Start-Sleep -Seconds 1

Write-Host "[START] Angular frontend    -> new window '$TitleFrontend'"
Start-Process -FilePath 'powershell.exe' -ArgumentList @(
    '-NoExit', '-NoProfile', '-Command',
    "`$host.UI.RawUI.WindowTitle = '$TitleFrontend'; & '$StartFrontendCmd'"
)

Write-Host ''
Write-Host '========================================'
Write-Host ' Development environment is starting'
Write-Host '========================================'
Write-Host "  Backend : $BackendUrl"
Write-Host "  Frontend: $FrontendUrl"
Write-Host ''
Write-Host '  The backend can take ~90 seconds on the first start; the frontend'
Write-Host '  needs a few seconds to compile. Watch the two windows for progress.'
Write-Host ''
Write-Host '  Stop both with:  scripts\stop-all.cmd   (or just close both windows).'
Write-Host ''
