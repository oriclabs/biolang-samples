# Runs every sample in every language and compares each output with expected/.
# Options are passed on: .\run-all.ps1 --impl bl,python --sample stats/ -v
# Tools and local packages are set by environment variables; see tools/run_samples.py.
$python = if ($env:PYTHON_REF) { $env:PYTHON_REF } elseif ($env:PYTHON) { $env:PYTHON } else { "python" }
Push-Location $PSScriptRoot
try {
    & $python tools/run_samples.py @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
