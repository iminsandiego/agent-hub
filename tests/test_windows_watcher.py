"""Exercise the launcher without a live task, provider, or server."""

import json
from pathlib import Path
import subprocess
import sys


SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"


def test_windowless_watcher_logs_output_and_returns_cli_status(tmp_path):
    profile = tmp_path / "test profile"
    profile.mkdir()
    config = profile / "client.json"
    config.write_text(json.dumps({
        "url": "http://localhost", "machine_id": "test",
        "state_dir": str(profile / "state"),
    }), encoding="utf-8")
    python = Path(sys.executable)
    if sys.platform == "win32":
        python = python.with_name("pythonw.exe")
    command = [python, SCRIPTS / "watch-windows.pyw", "--config", config,
               "--once", "--no-scan", "--timeout"]
    assert subprocess.run([*command, "180"], cwd=tmp_path, timeout=45).returncode == 0
    assert subprocess.run([*command, "601"], cwd=tmp_path, timeout=45).returncode == 1
    log = (profile / "watch.log").read_text(encoding="utf-8")
    assert log.count("watcher starting") == 2
    assert '"completed": 0' in log and "watcher exited code=0" in log
    assert "--timeout must be between" in log and "watcher exited code=1" in log
