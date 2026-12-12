# Saucebase bootstrap installer (Windows) — https://install.saucebase.dev
#
#   irm https://install.saucebase.dev/install.ps1 | iex
#
# Ensures PHP + Composer (via php.new), installs the global `saucebase` CLI,
# then runs `saucebase new`. The only global tools it touches are PHP and Composer.
#
# `iex` does not forward arguments, so run `saucebase new my-app` yourself after,
# or just let the CLI prompt for the project name.

$ErrorActionPreference = 'Stop'

# php.new one-liner kept in sync with the CLI's own prerequisite hints:
# packages/installer/src/Console/Commands/NewCommand.php -> displayPrerequisiteHints()

# Saucebase needs PHP 8.4+ (saucebase/installer and saucebase/core require "php": "^8.4").
function Test-PhpOk {
    if (-not (Get-Command php -ErrorAction SilentlyContinue)) { return $false }
    php -r 'exit(PHP_VERSION_ID >= 80400 ? 0 : 1);' *> $null
    return $LASTEXITCODE -eq 0
}

$hasComposer = Get-Command composer -ErrorAction SilentlyContinue

if ((Test-PhpOk) -and $hasComposer) {
    Write-Host "PHP 8.4+ and Composer already present — skipping php.new."
} else {
    Write-Host "Installing PHP 8.4+ and Composer via php.new..."
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    iex ((New-Object System.Net.WebClient).DownloadString('https://php.new/install/windows'))

    # php.new edits the registry PATH; refresh this session so composer is found.
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + `
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

if (-not (Test-PhpOk)) {
    $version = if (Get-Command php -ErrorAction SilentlyContinue) { php -r 'echo PHP_VERSION;' } else { 'missing' }
    Write-Host "Saucebase needs PHP 8.4+, but ``php`` is $version."
    Write-Host "Put PHP 8.4+ first on your PATH, then re-run."
    return  # not `exit`: under `irm | iex` that would close the user's PowerShell window
}

Write-Host "Installing the Saucebase CLI..."
composer global require saucebase/installer

# Make `saucebase` callable in this session.
$composerBin = composer global config bin-dir --absolute 2>$null
if ($composerBin) {
    $env:Path = "$composerBin;$env:Path"
}

saucebase new @args