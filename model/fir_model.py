"""Integer reference model of the FIR filter, coefficient generator and test vectors."""
from pathlib import Path

import numpy as np
from scipy.signal import firwin

ROOT = Path(__file__).resolve().parent.parent
TAPS = np.round(firwin(16, 0.25) * 32767).astype(int)


def fir(samples):
    """Bit-exact model: Q15 multiply-accumulate, round half up, saturate to 16 bits."""
    delay, out = [0] * 16, []
    for x in samples:
        delay = [int(x)] + delay[:-1]
        acc = sum(int(c) * d for c, d in zip(TAPS, delay))
        out.append(max(-32768, min(32767, (acc + 16384) >> 15)))
    return out


def stimulus():
    rng = np.random.default_rng(0)
    worst = [32767 if c >= 0 else -32768 for c in TAPS[::-1]]   # forces positive overflow
    worst_neg = [-32768 if c >= 0 else 32767 for c in TAPS[::-1]]  # forces negative overflow
    n = np.arange(500)
    tones = 12000 * np.sin(2 * np.pi * 0.03 * n) + 12000 * np.sin(2 * np.pi * 0.35 * n)
    parts = [[32767], [0] * 20, [20000] * 40, [0] * 20, worst, [0] * 20, worst_neg, [0] * 20,
             np.round(tones).astype(int), rng.integers(-32768, 32768, 3000)]
    return [int(v) for p in parts for v in p]


def main():
    assert np.array_equal(TAPS, TAPS[::-1]), "folded structure needs symmetric taps"
    lines = [f"    assign c[{i}] = {'-' if t < 0 else ''}16'sd{abs(t)};" for i, t in enumerate(TAPS[:8])]
    (ROOT / "rtl" / "coeffs.vh").write_text("\n".join(lines) + "\n")
    x = stimulus()
    y = fir(x)
    assert 32767 in y and -32768 in y, "stimulus must exercise saturation"
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    for name, data in (("input.hex", x), ("expected.hex", y)):
        (build / name).write_text("".join(f"{v & 0xFFFF:04x}\n" for v in data))
    (build / "count.vh").write_text(f"localparam N = {len(x)};\n")


if __name__ == "__main__":
    main()
