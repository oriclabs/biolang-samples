# Builds the C samples into c\build\, one program per sample.
#   .\c\build.ps1 C:\path\to\biolang-c-windows-x64      (or set $env:BIOLANG_C_DIR)
# Uses MinGW-w64 when mingw32-make is on PATH, otherwise CMake's default
# generator (Visual Studio, linking lib\biolang.lib).
# Then run one from the repository root: .\c\build\sequences_basics.exe
param([string]$BioLangCDir = $env:BIOLANG_C_DIR)
$ErrorActionPreference = 'Stop'
if (-not $BioLangCDir) {
    Write-Error 'usage: c\build.ps1 <unpacked biolang-c-windows-x64 folder> (or set $env:BIOLANG_C_DIR)'
}
Push-Location $PSScriptRoot
try {
    if (Get-Command mingw32-make -ErrorAction SilentlyContinue) {
        cmake -S . -B build -G 'MinGW Makefiles' "-DBIOLANG_C_DIR=$BioLangCDir" -DCMAKE_BUILD_TYPE=Release
    } else {
        cmake -S . -B build "-DBIOLANG_C_DIR=$BioLangCDir"
    }
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    cmake --build build --config Release
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Pop-Location
}
