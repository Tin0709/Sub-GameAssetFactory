"""Run Willow visibility pairs on Windows. Read clocks only, never set them."""
import argparse
import ctypes as ct
import json
from pathlib import Path
import subprocess
import time
from statistics import median

def run(engine, dest, reverse):
    project = Path(__file__).resolve().parents[3]
    dest.mkdir(parents=True, exist_ok=False)
    api = ct.WinDLL("nvml.dll")
    def checked(result):
        if result:
            raise RuntimeError(f"NVML returned {result}")
    checked(api.nvmlInit_v2())
    device = ct.c_void_p()
    def clock(index):
        value = ct.c_uint()
        checked(api.nvmlDeviceGetClockInfo(device, index, ct.byref(value)))
        return value.value
    samples = []
    try:
        checked(api.nvmlDeviceGetHandleByIndex_v2(0, ct.byref(device)))
        args = [engine, "--path", project, "--audio-driver", "Dummy",
                "--rendering-method", "mobile", "--rendering-driver", "d3d12",
                "--resolution", "1280x720", "--max-fps", "120", "--disable-vsync",
                "--quit-after", "5400", "res://scenes/dev/world/World.tscn",
                "--", f"review={dest}", "terrain=World", "perf", "mill_cost", "split_pair"]
        if reverse:
            args.append("split_reverse")
        with subprocess.Popen(args) as proc:
            while proc.poll() is None:
                samples.append((time.time(), clock(0), clock(2)))
                time.sleep(.025)
            if proc.returncode:
                raise RuntimeError(f"Godot exited {proc.returncode}")
    finally:
        api.nvmlShutdown()
    if not (dest/"perfWorld.json").exists():
        raise RuntimeError("The benchmark did not finish. Check Godot diagnostics.")
    (dest/"clocks.json").write_text(json.dumps(samples, separators=(",", ":")))

def compare(dest):
    samples = json.loads((dest/"clocks.json").read_text())
    views = json.loads((dest/"perfWorld.json").read_text())
    if set(views) != {"slab_turn","slab_foot","slab_side"}:
        raise ValueError("Expected the three Willow cameras")
    for name, rows in views.items():
        assert len(rows)==640 and all(len(r)==14 for r in rows)
        differences = []
        for block in range(16):
            chunk = rows[block*40:block*40+40]
            expected = [i for i in range(block*60,block*60+60) if i%30>=10]
            if [r[13] for r in chunk] != expected:
                raise ValueError(f"{name} has a missing or reordered frame")
            a,b = chunk[:20],chunk[20:]
            if a[0][11]:
                a,b = b,a
            assert all(r[11]==0 for r in a) and all(r[11]==1 for r in b)
            assert median(r[3] for r in b)>median(r[3] for r in a), name
            freq = [s for s in samples if chunk[0][12]-.055 <= s[0] <= chunk[-1][12]+.03]
            if len(freq)<10 or max(t[0]-s[0] for s,t in zip(freq,freq[1:]))>.065:
                continue
            if freq[0][0]>chunk[0][12] or freq[-1][0]<chunk[-1][12]:
                continue
            if len(set((s[1],s[2]) for s in freq))!=1:
                continue
            differences.append([median(r[i] for r in b)-median(r[i] for r in a)
                                for i in (0,1,2,3,4,5,6)])
        if not differences:
            print(name, "no stable pairs, inconclusive")
            continue
        print(name, len(differences), "stable pairs / 16. Median on-off deltas",
              "[frame ms, CPU ms, GPU ms, draws, primitives, shadow draws, shadow primitives]",
              [round(median(c),4) for c in zip(*differences)])

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("dest",type=Path)
    parser.add_argument("--engine")
    parser.add_argument("--reverse",action="store_true")
    args=parser.parse_args()
    if args.engine:
        run(args.engine,args.dest.resolve(),args.reverse)
    compare(args.dest)
