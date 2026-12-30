"""macOS advisory lock and timestamped VM sampler transport."""
import fcntl, os, sys, time, subprocess, threading
from pathlib import Path

os.umask(0o077)
with open('/tmp/blood-apps-comparison.lock','a') as lock:
    fcntl.flock(lock,fcntl.LOCK_EX)
    if sys.argv[1]=='browser':
        sys.exit(subprocess.call(['sh','bench/footprint.sh']))
    subprocess.run(['uptime'],stdout=sys.stderr,check=True)
    with open('results/guest.tsv','w') as log,open('bench/guest.sh') as script:
        sampler=subprocess.Popen(['ssh','-F',os.path.expanduser('~/.colima/_lima/colima-quay/ssh.config'),
              'lima-colima-quay','sh','-s','--',
              Path('.lab/ref-id').read_text().strip()],stdin=script,stdout=subprocess.PIPE,text=True)
        def copy():
            for line in sampler.stdout:
                print(time.monotonic_ns(),line.strip(),file=log,flush=True)
        th=threading.Thread(target=copy,daemon=True)
        th.start()
        try:
            for _ in range(160):
                if Path('results/guest.tsv').stat().st_size>0: break
                time.sleep(.1)
            else: raise RuntimeError('No VM samples')
            time.sleep(.5)
            assert sampler.poll() is None
            with open('results/times.tsv','w') as times:
                code=subprocess.call(['build/checks','measure',sys.argv[1]],stdout=times)
        finally:
            sampler.terminate()
            sampler.wait(timeout=5)
            th.join(1)
        if code == 0 and int(sys.argv[1]) > 1:
            code=subprocess.call(['sh','bench/footprint.sh'])
        sys.exit(code)
