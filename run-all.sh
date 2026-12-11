#!/bin/sh
# Runs every sample in every language and compares each output with expected/.
# Options are passed on: ./run-all.sh --impl bl,python --sample stats/ -v
# Tools and local packages are set by environment variables; see tools/run_samples.py.
cd "$(dirname "$0")" || exit 1
exec "${PYTHON_REF:-${PYTHON:-python3}}" tools/run_samples.py "$@"
