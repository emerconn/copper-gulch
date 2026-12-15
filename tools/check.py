"""Run the local Godot checks from any working directory."""

import argparse
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def run(*command):
    print("+", *command, flush=True)
    result = subprocess.run(
        command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=90
    )
    print(result.stdout, end="")
    # Godot can report script errors while returning success.
    if result.returncode or "ERROR:" in result.stdout:
        raise SystemExit(result.returncode or 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", nargs="?", default="check", choices=["check", "test", "lint", "format"])
    mode = parser.parse_args().mode
    os.chdir(ROOT)
    scripts = sorted(
        str(path)
        for path in Path(".").rglob("*.gd")
        if path.parts[0] not in {"addons", "builds"}
        and not any(part.startswith(".") for part in path.parts)
    )
    tests = sorted(Path("tests").rglob("test_*.gd"))
    if mode in ("check", "test") and not tests:
        raise SystemExit("No tests found under tests/")

    with tempfile.TemporaryDirectory() as home:
        os.environ.update(
            HOME=home,
            XDG_CACHE_HOME=f"{home}/cache",
            XDG_DATA_HOME=f"{home}/data",
            XDG_CONFIG_HOME=f"{home}/config",
        )
        if mode == "format":
            run("gdformat", *scripts)
            return
        if mode in ("check", "lint"):
            run("gdformat", "--check", *scripts)
            run("gdlint", *scripts)
        if mode == "lint":
            return
        godot = ("godot", "--headless", "--path", ".")
        run(*godot, "--import")
        run(*godot, "--quit-after", "10")
        for test in tests:
            run(*godot, "--script", f"res://{test}")
    print(f"All {mode} steps passed ({len(tests)} test scripts).")


if __name__ == "__main__":
    try:
        main()
    except FileNotFoundError as error:
        sys.exit(f"Missing command: {error.filename}")
    except subprocess.TimeoutExpired as error:
        sys.exit(f"Timed out: {error.cmd}")
