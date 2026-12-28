#!/usr/bin/env python3
"""Normal RemoteCall exact writes use the socket fast path.

The per-dispatch state-reply write must not take the ANE exact path: its 1.2 s
visibility wait plus transport quiesce made every RemoteCall take ~1.6 s.
Upstream's exact write uses the socket carrier when it is active. The TRO
worker's blocked helper writes are the only exception: they must keep the ANE
exact store because the socket readback path hung while the helper owned the
dummy mutex.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KRW = ROOT / "Cyanide/terminus/sources/krw"


def between(text, start, end):
    begin = text.index(start)
    return text[begin:text.index(end, begin)]


def main():
    private = (KRW / "krw_private.m").read_text()
    exact = between(private, "int krw_kwrite64_exact(uint64_t address",
                    "\nint krw_kwrite64_exact_blocked")
    assert "[context isStableSocketCarrierActive]" in exact
    assert "return krw_kwritebuf(address, &value, sizeof(value));" in exact
    # The fast path must be before the ANE fallback.
    assert exact.index("krw_kwritebuf") < exact.index("write64ExactAtAddress")
    blocked = between(private, "int krw_kwrite64_exact_blocked(uint64_t address",
                      "\nint krw_kwrite64_exact_noreadback")
    assert "write64ExactAtAddress:address value:value" in blocked
    assert "krw_kwritebuf" not in blocked.split("// These blocked writes", 1)[1]
    header = (KRW / "krw_private.h").read_text()
    assert "krw_kwrite64_exact_blocked(" in header

    worker = (KRW / "duo_worker_io.m").read_text()
    assert "krw_kwrite64_exact_blocked(" in worker
    post_wake = between(worker, "static int RCIOWorkerRestorePostWake(",
                        "\nstatic BOOL RCIOWorkerTROScript(")
    assert "krw_kwrite64_exact_blocked" in post_wake
    normal_rpc = between(worker, "case RCDuoWorkerOpWrite64:",
                         "case RCDuoWorkerOpMax64:")
    assert "krw_kwrite64_exact(request.address" in normal_rpc
    assert "krw_kwrite64_exact_blocked" not in normal_rpc
    max_rpc = between(worker, "case RCDuoWorkerOpMax64:",
                      "case RCDuoWorkerOpQuiesce:")
    assert "RCIOKmax64(request.address" in max_rpc

    duo = (KRW / "duo_milestone.m").read_text()
    rcwrite = between(duo, "static BOOL RCWrite64(", "static BOOL RCWriteMonotonicMax64(")
    assert "krw_kwrite64_exact(address, value);" in rcwrite
    assert "krw_kwrite64_exact_blocked" not in rcwrite

    # Regressions are caught at the source; the actual carrier speed is
    # measured by the device RemoteCall self-tests.
    print("PASS: normal RemoteCall exact writes use socket; TRO blocked writes keep ANE exact")


if __name__ == "__main__":
    main()
