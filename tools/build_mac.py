"""Builds one Mac download per processor type. The ready made Godot template holds both types at once,
which would make the file too large for a GitHub branch. Run from the repository root after an import.
python tools/build_mac.py  ->  out/ColomboCruise_Mac.zip (Apple silicon) and out/ColomboCruise_Mac_Intel.zip"""
import glob, os, re, struct, subprocess, sys, zipfile
T = sorted(glob.glob(os.path.expanduser("~/.local/share/godot/export_templates/4.4.1.stable/macos.zip")))[0]
P = "game/export_presets.cfg"; original = open(P).read(); os.makedirs("build/macos", exist_ok=True); os.makedirs("out", exist_ok=True)
def thin(src, dst, cpu, arch):
    with zipfile.ZipFile(src) as a, zipfile.ZipFile(dst, "w", zipfile.ZIP_STORED) as b:
        for i in a.infolist():
            if "MacOS/godot_macos_debug" in i.filename: continue
            d = a.read(i)
            if i.filename.endswith("release.universal"):
                n = struct.unpack(">I", d[4:8])[0]
                for k in range(n):
                    c, _, off, size, _ = struct.unpack(">5I", d[8+20*k:28+20*k])
                    if c == cpu: part = d[off:off+size]
                j = zipfile.ZipInfo(i.filename.replace("universal", arch), i.date_time); j.external_attr = i.external_attr; b.writestr(j, part)
            else: b.writestr(i, d)
try:
    for cpu, arch, out in ((0x0100000c, "arm64", "ColomboCruise_Mac.zip"), (0x01000007, "x86_64", "ColomboCruise_Mac_Intel.zip")):
        t = os.path.abspath(f"build/macos/template_{arch}.zip"); thin(T, t, cpu, arch); i = original.index('name="macOS"'); a, b = original[:i], original[i:]
        b = b.replace('binary_format/architecture="universal"', f'custom_template/release="{t}"\nbinary_format/architecture="{arch}"', 1)
        b = b.replace("texture_format/%s=true" % ("s3tc_bptc" if arch == "arm64" else "etc2_astc"), "texture_format/%s=false" % ("s3tc_bptc" if arch == "arm64" else "etc2_astc"), 1); open(P, "w").write(a+b)
        r = subprocess.run(["godot", "--headless", "--path", "game", "--export-release", "macOS", os.path.abspath("out/"+out)], capture_output=True, text=True); os.remove(t)
        print(out, r.returncode, round(os.path.getsize("out/"+out)/1e6, 1), "MB"); print("\n".join(l for l in (r.stdout+r.stderr).split("\n") if re.search("ERROR.*(export|template|sign)", l, re.I))[:800])
finally: open(P, "w").write(original)
