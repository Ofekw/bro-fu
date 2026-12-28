"""Runs a command, but stops it after so many seconds: limit.py SECONDS COMMAND ..."""
import shutil, subprocess, sys

run = subprocess.Popen([shutil.which(sys.argv[2]) or sys.argv[2], *sys.argv[3:]])
try:
    sys.exit(run.wait(float(sys.argv[1])))
except subprocess.TimeoutExpired:
    subprocess.run(["taskkill", "/T", "/F", "/PID", str(run.pid)], capture_output=True)
    print("STOPPED after", sys.argv[1], "s", flush=True)
    sys.exit(1)