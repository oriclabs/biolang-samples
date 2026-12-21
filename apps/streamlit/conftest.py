# With BIOLANG_RESULTS=<file>, the tests write what they checked as JSON, the
# form apps/README.md describes, for the "Web apps" workflow and Learn.
import json
import os
import platform
from datetime import datetime, timezone
from importlib.metadata import version

_checks = []


def pytest_runtest_logreport(report):
    if report.when == "call" or (report.when == "setup" and report.failed):
        doc = report.head_line.replace("test_", "").replace("_", " ")
        _checks.append({"name": doc, "ok": report.passed})


def pytest_sessionfinish(session, exitstatus):
    path = os.environ.get("BIOLANG_RESULTS")
    if not path:
        return
    import biolang as bl

    results = {
        "app": "streamlit",
        "run": os.environ.get("RUN_URL", ""),
        "run_date": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "system": f"{platform.system()} {platform.release()}",
        "device": "Chromium",
        "versions": {"engine": bl.version(), "sdks": {"python": version("biolang")}, "framework": f"Streamlit {version('streamlit')}"},
        "checks": _checks,
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)
