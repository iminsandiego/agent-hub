"""Run the installed watcher with pythonw.exe and keep its output beside client.json."""

import argparse
import traceback
from contextlib import redirect_stderr, redirect_stdout
from datetime import datetime
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", required=True, type=Path)
    args, watch_args = parser.parse_known_args()
    config = args.config.expanduser().resolve()
    # pythonw has no standard streams. Run in this process so ending the
    # scheduled task also ends the watcher and preserves its exit status.
    with config.with_name("watch.log").open("a", encoding="utf-8", buffering=1) as log:
        with redirect_stdout(log), redirect_stderr(log):
            print(datetime.now().astimezone().isoformat(), "watcher starting")
            try:
                from agent_hub.cli import main as cli

                code = cli(["--config", str(config), "watch", *watch_args])
            except Exception:
                traceback.print_exc()
                code = 1
            print(datetime.now().astimezone().isoformat(), f"watcher exited code={code}")
            return code


if __name__ == "__main__":
    raise SystemExit(main())
