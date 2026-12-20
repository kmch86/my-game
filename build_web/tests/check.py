"""Run from an isolated temporary Godot user directory."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
root = here.parents[1]
engine = sys.argv[1] if len(sys.argv) > 1 else "godot"
with tempfile.TemporaryDirectory(prefix="golmok-test-") as profile:
    env = os.environ.copy()
    for name in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME","HOME"):
        env[name] = profile
    env["GOLMOK_TEMP_TEST"] = "1"
    result = subprocess.run([engine, "--headless", "--path",str(root),"--script",str(here/"notebook.gd")],
                            env=env,timeout=90)
    sys.exit(result.returncode)
