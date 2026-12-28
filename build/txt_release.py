# Disassembly of a release's compiled scripts for the test gate (build/test_gate.py).
# A permanent tool since 0.40.0: the folder build/_txt_release is kept between cuts (it is in .gitignore)
# so that before every cut the NEW cases of the gate can be shown to FAIL on the previous release first.
#
# Usage:   python -I -B -X utf8 build/txt_release.py dist/ServitudeNet-<version>.zip [--out <another folder inside build>]
#          (--out: write elsewhere, e.g. a temporary folder while _txt_release still holds the previous release)
#          python -I -B -X utf8 build/txt_release.py --pex <a folder of compiled .pex> --out <folder inside build>
#          (--pex, 0.42.0: the scripts of a cut that has no zip yet - what `build.ps1 -CompileOnly` wrote into
#          dist\ServitudeNet\Scripts; --out is needed then, so the release in _txt_release stays)
#
# What it touches: reads the zip (or the folder of .pex); takes the scripts the gate needs out of it into its own
# empty temporary folder build/_txt_tmp (inside the project, removed at the end); runs the tutorial
# compiler's `read` command on every one of them; writes <out>/<name>.txt - the folder
# build/_txt_release is cleared first, so it always holds ONE release (the last one handed in).
# Nothing outside the project.
import os, shutil, subprocess, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "_txt_release")
TMP = os.path.join(HERE, "_txt_tmp")
COMPILER = r"E:\Claude skyrim mods\Tutorial-SkyrimNet-ExamplePlugin-main\SkyrimNet-ExamplePlugin-main\external-tools\papyrus-compiler_2026_03_15\papyrus-compiler\papyrus.exe"

# (the script inside the zip's Scripts/, the name of the disassembly file the gate is given)
WANTED = [("MPN_State", "state"), ("MPN_UI", "ui"), ("MPN_Bridge", "bridge"), ("pc_Owner", "owner"),
          ("MPN_Blocks", "blocks"), ("MPN_Actions", "actions"), ("pc_DealsQuest", "deals"), ("MPN_Events", "events"),
          ("SN_Rules", "rules"), ("pp_eventManager", "eventmanager"), ("SN_Collar", "collar"), ("MPN_Scenes", "scenes"),
          ("pc_PetQuests", "petquests"),      # 0.40.1: the errands' texts
          ("MPN_MCM", "mcm")]                 # 0.42.0: the MCM's service button (mcm_380) and its two debug buttons that are gone


def main(zip_path, out_dir=None, pex_dir=None):
    out = out_dir or OUT
    if out_dir:
        if not os.path.abspath(out).startswith(HERE + os.sep):
            sys.exit("--out must be a folder inside the project's build folder: " + out)
        os.makedirs(out, exist_ok=True)
    if pex_dir:
        if not os.path.isdir(pex_dir):
            sys.exit("no such folder of .pex: " + pex_dir)
    elif not os.path.isfile(zip_path):
        sys.exit("no such zip: " + zip_path)
    if not os.path.isfile(COMPILER):
        sys.exit("the compiler's `read` command is not where it was: " + COMPILER)
    if os.path.isdir(TMP):
        shutil.rmtree(TMP)
    os.makedirs(TMP)
    os.makedirs(OUT, exist_ok=True)
    if not out_dir:                      # the permanent folder always holds one release only
        for old in os.listdir(OUT):
            os.remove(os.path.join(OUT, old))
    done = 0
    z = None if pex_dir else zipfile.ZipFile(zip_path)
    try:
        names = {} if pex_dir else {n.replace("\\", "/"): n for n in z.namelist()}
        for script, out_name in WANTED:
            pex = os.path.join(TMP, script + ".pex")
            if pex_dir:
                if not os.path.isfile(os.path.join(pex_dir, script + ".pex")):
                    print("  (no %s.pex in %s - skipped)" % (script, pex_dir))
                    continue
                shutil.copyfile(os.path.join(pex_dir, script + ".pex"), pex)
            else:
                member = names.get("Scripts/" + script + ".pex")
                if member is None:
                    print("  (no %s.pex in this release - skipped)" % script)
                    continue
                with z.open(member) as src, open(pex, "wb") as dst:
                    shutil.copyfileobj(src, dst)
            r = subprocess.run([COMPILER, "read", pex], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            text = r.stdout.decode("utf-8", errors="replace").replace("\r\n", "\n")
            with open(os.path.join(out, out_name + ".txt"), "w", encoding="utf-8", newline="\n") as f:
                f.write(text)
            if "name: '" not in text:
                print("  %s: the compiler printed no function table (exit %s) %s" % (script, r.returncode, r.stderr.decode("utf-8", "replace")[:200]))
                continue
            done += 1
            print("  %s -> %s.txt (%d functions)" % (
                script, out_name, sum(1 for l in text.split("\n") if l.strip().startswith("name: '") and l.count("\t") == 3)))
    finally:
        if z is not None:
            z.close()
    shutil.rmtree(TMP, ignore_errors=True)
    print("%d of %d scripts disassembled into %s%s" % (done, len(WANTED), out, " (from " + pex_dir + ")" if pex_dir else ""))


def arg_after(args, flag):
    """The value that follows a flag, or None."""
    return args[args.index(flag) + 1] if flag in args and args.index(flag) + 1 < len(args) else None


if __name__ == "__main__":
    a = sys.argv[1:]
    pex_arg = arg_after(a, "--pex")
    pos = [x for x in a if not x.startswith("--") and x not in (arg_after(a, "--out"), pex_arg)]
    main("" if pex_arg or not pos else pos[0], arg_after(a, "--out"), pex_arg)
