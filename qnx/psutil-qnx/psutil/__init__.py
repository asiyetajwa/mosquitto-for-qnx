"""A minimal psutil stand-in for QNX.

psutil has no QNX backend. Two of Mosquitto's upstream tests need only
psutil.Process(pid).cpu_times().user and psutil.Process(pid).memory_info().vms,
so this module provides those two calls, read from QNX's process manager with
devctl(DCMD_PROC_INFO) and devctl(DCMD_PROC_MAPINFO) by the qnx-procinfo helper
(qnx/procinfo.c). Everything else raises NotImplementedError. It is staged on the
QNX target only for running the upstream test suite.
"""
import collections
import os
import shutil
import subprocess

__version__ = "0.0-qnx"

pcputimes = collections.namedtuple("pcputimes", ["user", "system", "children_user", "children_system"])
pmem = collections.namedtuple("pmem", ["rss", "vms"])


class NoSuchProcess(Exception):
    pass


def _helper():
    return shutil.which("qnx-procinfo") or os.path.join(os.path.dirname(__file__), "qnx-procinfo")


class Process:
    def __init__(self, pid=None):
        self.pid = os.getpid() if pid is None else int(pid)

    def _read(self):
        r = subprocess.run([_helper(), str(self.pid)], capture_output=True, text=True)
        if r.returncode != 0:
            raise NoSuchProcess(r.stderr.strip())
        user_ns, system_ns, vms = (int(x) for x in r.stdout.split())
        return user_ns, system_ns, vms

    def cpu_times(self):
        user_ns, system_ns, _ = self._read()
        return pcputimes(user_ns / 1e9, system_ns / 1e9, 0.0, 0.0)

    def memory_info(self):
        _, _, vms = self._read()
        return pmem(None, vms)

    def __getattr__(self, name):
        raise NotImplementedError(f"psutil.Process.{name} is not provided by the QNX stand-in")
