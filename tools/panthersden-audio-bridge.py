#!/usr/bin/env python3
"""Panther's Den audio bridge.

Reads Cava's raw 8-bit binary output from a named pipe and writes a
combined audio snapshot to a small text file the QML wallpaper polls.

Output format (one line, comma-separated, ints 0..255):
    intensity,bar1,bar2,...,barN

  - intensity: max bar across the frame — captures peaks better than
    mean for the audio-reactive twinkle effect.
  - bars: the raw 32 bar values for the visualizer.

Files:
  $XDG_RUNTIME_DIR/panthersden-cava       (input fifo, fed by cava)
  $XDG_RUNTIME_DIR/panthersden-intensity  (output text, see format above)

Designed to be run as a systemd user service, with cava as a
peer service. Both must be started for reactivity to flow.
"""
from __future__ import annotations

import os
import sys
import time

BARS = 32  # must match cava config bars=
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR")
if not RUNTIME_DIR:
    print("XDG_RUNTIME_DIR not set; refusing to run", file=sys.stderr)
    sys.exit(1)

FIFO_PATH = os.path.join(RUNTIME_DIR, "panthersden-cava")
OUT_PATH  = os.path.join(RUNTIME_DIR, "panthersden-intensity")
TMP_PATH  = OUT_PATH + ".tmp"


def ensure_fifo() -> None:
    """Create the input fifo if it doesn't exist; recreate if it's a regular file."""
    if os.path.exists(FIFO_PATH):
        if not os.path.isfile(FIFO_PATH) and os.path.exists(FIFO_PATH):
            try:
                import stat
                if stat.S_ISFIFO(os.stat(FIFO_PATH).st_mode):
                    return
            except OSError:
                pass
            os.remove(FIFO_PATH)
        elif os.path.isfile(FIFO_PATH):
            os.remove(FIFO_PATH)
    if not os.path.exists(FIFO_PATH):
        os.mkfifo(FIFO_PATH, mode=0o600)


def write_snapshot(intensity: int, bars: bytes = b"") -> None:
    intensity = max(0, min(255, int(intensity)))
    bars_csv = ",".join(str(b) for b in bars)
    line = f"{intensity},{bars_csv}\n" if bars else f"{intensity}\n"
    with open(TMP_PATH, "w") as f:
        f.write(line)
    os.rename(TMP_PATH, OUT_PATH)


def main() -> None:
    ensure_fifo()
    write_snapshot(0, bytes(BARS))   # publish initial silence so QML reads something immediately

    # Cava may not be running yet; opening the fifo for read blocks until a
    # writer connects. That's the desired behavior — we wake when audio starts.
    while True:
        try:
            with open(FIFO_PATH, "rb") as fifo:
                while True:
                    frame = fifo.read(BARS)
                    if len(frame) < BARS:
                        # Cava disconnected (or partial read). Bail to outer
                        # loop, which re-opens and waits for the next writer.
                        break
                    write_snapshot(max(frame), frame)
        except FileNotFoundError:
            # Fifo was deleted out from under us — recreate and retry.
            ensure_fifo()
            time.sleep(0.5)
        except OSError as e:
            print(f"audio bridge: {e}", file=sys.stderr)
            time.sleep(1.0)
        # Between cava restarts, publish silence so QML doesn't twinkle stale.
        write_snapshot(0, bytes(BARS))


if __name__ == "__main__":
    main()
