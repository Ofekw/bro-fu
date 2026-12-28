"""Runs Godot out of sight: python tools\\quiet.py <any Godot arguments>

The window opens on a separate, invisible Windows desktop, so it renders normally but can't take
the keyboard from whoever is using the laptop. Everything it starts ends when this script does.
"""
import ctypes
import msvcrt
import os
import subprocess
import sys
import tempfile
import threading
import time
from ctypes import wintypes
from pathlib import Path

DESKTOP = f"bro-fu-capture-{os.getpid()}"  # An f-string is C#'s $"".

# ctypes is Python's P/Invoke. Each class below mirrors a Win32 struct, field by field.
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
user32 = ctypes.WinDLL("user32", use_last_error=True)


class StartupInfo(ctypes.Structure):
    _fields_ = [
        ("cb", wintypes.DWORD), ("reserved", wintypes.LPWSTR), ("desktop", wintypes.LPWSTR),
        ("title", wintypes.LPWSTR), ("x", wintypes.DWORD), ("y", wintypes.DWORD),
        ("width", wintypes.DWORD), ("height", wintypes.DWORD), ("columns", wintypes.DWORD),
        ("rows", wintypes.DWORD), ("fill", wintypes.DWORD), ("flags", wintypes.DWORD),
        ("show", wintypes.WORD), ("reserved2_size", wintypes.WORD), ("reserved2", ctypes.c_void_p),
        ("stdin", wintypes.HANDLE), ("stdout", wintypes.HANDLE), ("stderr", wintypes.HANDLE),
    ]


class ProcessInfo(ctypes.Structure):
    _fields_ = [("process", wintypes.HANDLE), ("thread", wintypes.HANDLE),
                ("process_id", wintypes.DWORD), ("thread_id", wintypes.DWORD)]


class JobLimits(ctypes.Structure):
    # JOBOBJECT_EXTENDED_LIMIT_INFORMATION; only `flags` is used, the rest is there for its size.
    _fields_ = [
        ("process_time", ctypes.c_int64), ("job_time", ctypes.c_int64), ("flags", wintypes.DWORD),
        ("min_set", ctypes.c_size_t), ("max_set", ctypes.c_size_t), ("active", wintypes.DWORD),
        ("affinity", ctypes.c_size_t), ("priority", wintypes.DWORD), ("scheduling", wintypes.DWORD),
        ("io", ctypes.c_uint64 * 6), ("process_memory", ctypes.c_size_t),
        ("job_memory", ctypes.c_size_t), ("peak_process", ctypes.c_size_t), ("peak_job", ctypes.c_size_t),
    ]


class JobCounts(ctypes.Structure):
    # JOBOBJECT_BASIC_ACCOUNTING_INFORMATION; only `active`, the processes still running, is used.
    _fields_ = [("times", ctypes.c_int64 * 4), ("page_faults", wintypes.DWORD), ("started", wintypes.DWORD),
                ("active", wintypes.DWORD), ("terminated", wintypes.DWORD)]


# Without a declared return type ctypes assumes a 32-bit int, which would cut a 64-bit handle in half.
user32.CreateDesktopW.restype = wintypes.HANDLE
kernel32.CreateJobObjectW.restype = wintypes.HANDLE
kernel32.SetInformationJobObject.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_void_p, wintypes.DWORD]
kernel32.QueryInformationJobObject.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_void_p, wintypes.DWORD,
                                              ctypes.c_void_p]
kernel32.AssignProcessToJobObject.argtypes = [wintypes.HANDLE, wintypes.HANDLE]
kernel32.TerminateJobObject.argtypes = [wintypes.HANDLE, wintypes.UINT]
kernel32.CreateProcessW.argtypes = [
    wintypes.LPCWSTR, wintypes.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, wintypes.BOOL, wintypes.DWORD,
    ctypes.c_void_p, wintypes.LPCWSTR, ctypes.POINTER(StartupInfo), ctypes.POINTER(ProcessInfo)]
kernel32.ResumeThread.argtypes = [wintypes.HANDLE]
kernel32.WaitForSingleObject.argtypes = [wintypes.HANDLE, wintypes.DWORD]
kernel32.GetExitCodeProcess.argtypes = [wintypes.HANDLE, ctypes.POINTER(wintypes.DWORD)]
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]


def _checked(result):
    if not result:
        raise ctypes.WinError(ctypes.get_last_error())
    return result


class Hidden:
    """One program on the hidden desktop. Use it in a `with` block, Python's version of `using`."""

    # Set on the class itself, so they work like C# statics. Windows closes the desktop when this script ends:
    # closing it after each program would trip up another one starting at that moment.
    _desktop = None
    _opening = threading.Lock()

    def __init__(self, command, log):
        with Hidden._opening:
            Hidden._desktop = Hidden._desktop or _checked(
                user32.CreateDesktopW(DESKTOP, None, None, 0, 0x10000000, None))
        # Closing the job ends every process in it, even if this script is killed first.
        self._job = _checked(kernel32.CreateJobObjectW(None, None))
        limits = JobLimits(flags=0x2000)  # KILL_ON_JOB_CLOSE
        _checked(kernel32.SetInformationJobObject(self._job, 9, ctypes.byref(limits), ctypes.sizeof(limits)))
        output = msvcrt.get_osfhandle(log.fileno())
        os.set_handle_inheritable(output, True)
        start = StartupInfo(cb=ctypes.sizeof(StartupInfo), desktop=DESKTOP, flags=0x100, stdout=output, stderr=output)
        self._info = ProcessInfo()
        line = ctypes.create_unicode_buffer(subprocess.list2cmdline([str(part) for part in command]))
        # Start suspended (0x4) so the program joins the job before it can launch helpers.
        _checked(kernel32.CreateProcessW(None, line, None, None, True, 0x4, None, None,
                                         ctypes.byref(start), ctypes.byref(self._info)))
        _checked(kernel32.AssignProcessToJobObject(self._job, self._info.process))
        kernel32.ResumeThread(self._info.thread)

    def wait(self, seconds):
        """Returns the exit code, or None if the program is still running after `seconds`."""
        if kernel32.WaitForSingleObject(self._info.process, int(seconds * 1000)):
            return None
        code = wintypes.DWORD()
        kernel32.GetExitCodeProcess(self._info.process, ctypes.byref(code))
        return code.value

    def __enter__(self):
        return self

    def __exit__(self, *error):  # Runs on every way out of the block, like Dispose().
        kernel32.CloseHandle(self._info.thread)
        kernel32.CloseHandle(self._info.process)
        kernel32.TerminateJobObject(self._job, 1)
        counts = JobCounts()
        for _ in range(100):  # Windows ends them in its own time, and their files stay locked until it has.
            kernel32.QueryInformationJobObject(self._job, 1, ctypes.byref(counts), ctypes.sizeof(counts), None)
            if not counts.active:
                break
            time.sleep(0.05)
        kernel32.CloseHandle(self._job)


def find_godot():
    """$env:GODOT if set, else the newest Godot 4.8 under %LOCALAPPDATA%\\Programs."""
    if named := os.environ.get("GODOT"):  # `:=` assigns inside the condition, like C#'s `is { } named`.
        # The console build only relaunches the real one, which would then miss the time limit.
        real = Path(named.replace("_console.exe", ".exe"))
        return real if real.exists() else Path(named)
    folder = Path(os.environ["LOCALAPPDATA"]) / "Programs"  # Path overloads `/` to join parts.
    found = sorted(path for path in folder.glob("Godot*4.8*/Godot_v4.8*.exe") if "console" not in path.name)
    if not found:
        sys.exit("Godot 4.8 not found. Set the GODOT environment variable to its .exe.")
    return found[-1]


def godot(arguments, seconds=300):
    """Runs Godot and returns (exit code, everything it printed). The code is None after a timeout."""
    with tempfile.TemporaryFile() as log:
        with Hidden([find_godot(), *arguments], log) as program:  # `*` spreads a list into another.
            code = program.wait(seconds)
        log.seek(0)
        return code, log.read().decode("utf-8", errors="replace").replace("\r\n", "\n")


# True only when run as a script; importing this file as a module skips it. Like having a Main().
if __name__ == "__main__":
    result, text = godot(sys.argv[1:])
    print(text)
    sys.exit("Stopped after 300 seconds." if result is None else result)
