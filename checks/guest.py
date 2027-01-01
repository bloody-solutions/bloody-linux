import os
import select
import subprocess
import time


class Guest:
    def __init__(self, args):
        self.proc = subprocess.Popen(args, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     stderr=subprocess.STDOUT, bufsize=0)
        self.log = b""
        self.offset = 0

    def send(self, line):
        self.proc.stdin.write(line.encode("ascii") + b"\n")

    def expect(self, marker, seconds=25):
        goal = marker.encode("ascii")
        deadline = time.monotonic() + seconds
        while goal not in self.log[self.offset:]:
            left = deadline - time.monotonic()
            if left <= 0 or not select.select([self.proc.stdout], [], [], left)[0]:
                raise TimeoutError(f"Waiting for {marker!r}")
            part = os.read(self.proc.stdout.fileno(), 8192)
            if not part:
                raise RuntimeError(f"Guest stopped before {marker!r}")
            self.log += part.replace(b"\r", b"")
        self.offset = self.log.index(goal, self.offset) + len(goal)

    def close(self):
        try:
            if self.proc.poll() is None:
                self.proc.terminate()
                self.proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            self.proc.kill()
            self.proc.wait()
        finally:
            print(self.log.decode("utf-8", "replace"), end="")
