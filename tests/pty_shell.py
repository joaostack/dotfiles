"""Run the Zsh integration test with a real POSIX pseudo-terminal."""
import errno
import os
import pty
import sys


def main() -> int:
    pid, fd = pty.fork()
    if pid == 0:
        os.execlp("zsh", "zsh", "-ic", os.environ["ZSH_TEST_COMMAND"])
    try:
        while True:
            try:
                chunk = os.read(fd, 8192)
            except OSError as exc:
                if exc.errno != errno.EIO:
                    raise
                break
            if not chunk:
                break
            os.write(sys.stdout.fileno(), chunk)
    finally:
        os.close(fd)
    _, status = os.waitpid(pid, 0)
    return os.waitstatus_to_exitcode(status)


if __name__ == "__main__":
    raise SystemExit(main())
