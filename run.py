"""Generate vectors, compile with Icarus Verilog and run the self-checking testbench."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / "build"

subprocess.run([sys.executable, ROOT / "model" / "fir_model.py"], check=True)
subprocess.run(["iverilog", "-g2001", "-Wall", "-I", ROOT / "rtl", "-I", BUILD, "-o", BUILD / "sim.vvp",
                ROOT / "rtl" / "fir.v", ROOT / "tb" / "tb_fir.v"], check=True)
out = subprocess.run(["vvp", "sim.vvp"], cwd=BUILD, check=True, capture_output=True, text=True).stdout
print(out)
sys.exit(0 if "ALL TESTS PASSED" in out else 1)
