#Requires -Version 5.1
<#
  Sets up everything this Neovim config needs on Windows.

  Run from the repo root (next to init.lua):
      powershell -ExecutionPolicy Bypass -File .\install.ps1

  Options:
      -NoFont   skip the Nerd Font install
      -NoLink   install tools only, don't touch %LOCALAPPDATA%\nvim

  Safe to re-run: anything already installed is skipped.
#>
param(
  [switch]$NoFont,
  [switch]$NoLink
)

$ErrorActionPreference = "Stop"

function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Ok($msg)   { Write-Host "    $msg" -ForegroundColor Green }
function Warn($msg) { Write-Host "    $msg" -ForegroundColor Yellow }

# Pick up PATH changes made by installers without reopening the terminal
function Update-SessionPath {
  $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
  $user    = [Environment]::GetEnvironmentVariable("Path", "User")
  $env:Path = "$machine;$user"
}

function Test-Cmd($name) {
  return [bool](Get-Command $name -ErrorAction SilentlyContinue)
}

function Install-Tool($exe, $wingetId, $label) {
  if (Test-Cmd $exe) {
    Ok "$label already installed"
    return
  }
  Write-Host "    installing $label ($wingetId)..."
  winget install --id $wingetId -e --source winget `
    --accept-package-agreements --accept-source-agreements --silent
  if ($LASTEXITCODE -ne 0) {
    throw "winget failed to install $label (exit code $LASTEXITCODE)"
  }
  Update-SessionPath
}

# ------------------------------------------------------------------
# 0. Preconditions
# ------------------------------------------------------------------
if (-not (Test-Cmd "winget")) {
  throw "winget not found. Install 'App Installer' from the Microsoft Store, then re-run."
}
if (-not (Test-Path (Join-Path $PSScriptRoot "init.lua"))) {
  throw "init.lua not found next to this script. Put install.ps1 in the repo root."
}

# ------------------------------------------------------------------
# 1. Tools
# ------------------------------------------------------------------
Step "Installing tools"
Install-Tool "git"  "Git.Git"                 "Git (lazy.nvim, gitsigns)"
Install-Tool "nvim" "Neovim.Neovim"           "Neovim"
Install-Tool "rg"   "BurntSushi.ripgrep.MSVC" "ripgrep (Telescope grep)"
Install-Tool "fd"   "sharkdp.fd"              "fd (Telescope file finder)"

# LLVM gives us clangd (LSP) and clang (vim.env.CC, treesitter parser builds).
# Its installer does not add itself to PATH, so we do that here.
$llvmBin = Join-Path $env:ProgramFiles "LLVM\bin"
if (-not (Test-Cmd "clangd") -and -not (Test-Path (Join-Path $llvmBin "clangd.exe"))) {
  Install-Tool "clangd" "LLVM.LLVM" "LLVM (clangd + clang)"
} else {
  Ok "LLVM (clangd + clang) already installed"
}
if (-not (Test-Cmd "clangd")) {
  if (Test-Path (Join-Path $llvmBin "clangd.exe")) {
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if (-not $userPath) { $userPath = "" }
    if (($userPath -split ";") -notcontains $llvmBin) {
      [Environment]::SetEnvironmentVariable("Path",
