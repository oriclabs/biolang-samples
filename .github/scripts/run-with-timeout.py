"""Runs a command, and stops it and everything it started after a time.

    python3 run-with-timeout.py <seconds> <command> [argument ...]

Exits with the command's own code, or 124 when the time ran out. (macOS has
no timeout command.)
"""

import os
import signal
import subprocess
import sys

run = subprocess.Popen(sys.argv[2:], start_new_session=True)
try:
    sys.exit(run.wait(timeout=float(sys.argv[1])))
except subprocess.TimeoutExpired:
    os.killpg(run.pid, signal.SIGKILL)
    sys.exit(124)
