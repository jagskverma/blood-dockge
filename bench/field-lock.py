"""macOS advisory lock and timestamping for the Linux guest sampler only."""
import fcntl,os,subprocess,sys,threading,time
from pathlib import Path

os.umask(0o077)
base=Path("results/holdout")
def sample(group):
    target=Path(".lab/holdout/refs",group).read_text().strip()
    path=base/"samples"/(group+".guest")
    out=base/"times"/(group+".tsv")
    if out.exists() or len(target)!=64 or not target.isalnum():
        raise SystemExit("Refuse to overwrite trial or use unverified manager")
    with path.open("w") as log,open("bench/guest.sh") as script:
        sampler=subprocess.Popen(["ssh","-F",os.path.expanduser("~/.colima/_lima/colima-quay/ssh.config"),
            "lima-colima-quay","sh","-s","--",target],stdin=script,stdout=subprocess.PIPE,text=True)
        def copy():
            for line in sampler.stdout:
                print(time.monotonic_ns(),line.strip(),file=log,flush=True)
        th=threading.Thread(target=copy,daemon=True)
        th.start()
        try:
            for _ in range(160):
                if path.stat().st_size>0: break
                time.sleep(.1)
            else: raise RuntimeError("No VM samples")
            if sampler.poll() is not None: raise RuntimeError("Guest sampler exited")
            with out.open("x") as results:
                subprocess.run(["build/field","field",group,"times"],stdout=results,check=True)
            if sampler.poll() is not None: raise RuntimeError("Guest sampler exited")
        finally:
            sampler.terminate()
            sampler.wait(timeout=5)
            th.join(1)

groups=subprocess.check_output(["build/field","eligible"],text=True).strip().splitlines()
if sys.argv[1:]:
    if not set(sys.argv[1:]).issubset(groups): raise SystemExit("not eligible")
    groups=sys.argv[1:]
with open("/tmp/blood-apps-comparison.lock","a") as lock:
    fcntl.flock(lock,fcntl.LOCK_EX)
    subprocess.run(["uptime"],check=True)
    for group in groups:
        print("trial",group,flush=True)
        sample(group)
    subprocess.run(["uptime"],check=True)
