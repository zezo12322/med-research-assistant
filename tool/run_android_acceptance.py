"""Three separate Android processes: old-format fixture, migration, cold reopen.

No patient data or production application ID is read, installed, stopped or reset.
"""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time

parser = argparse.ArgumentParser()
parser.add_argument('--device', required=True)
parser.add_argument('--run-id', required=True)
parser.add_argument('--allow-physical-device', action='store_true')
parser.add_argument('--allow-host-resolve', action='store_true')
args = parser.parse_args()
if not re.fullmatch(r'[a-zA-Z0-9_-]{1,80}',args.run_id): parser.error('Invalid run ID')
if not args.device.startswith('emulator-') and not args.allow_physical_device:
    parser.error('This command defaults to an emulator. Use an explicitly dedicated test device for physical-device acceptance.')
repo = Path(__file__).resolve().parents[1]
adb = shutil.which('adb')
if not adb:
    sdk = Path(os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT') or '')
    adb = str(sdk/'platform-tools'/('adb.exe' if os.name == 'nt' else 'adb'))
identity = 'com.medresearch.assistant.upgradetest'
report = {'runId':args.run_id,'applicationId':identity,'deviceKind':'emulator' if args.device.startswith('emulator-') else 'dedicated test device','phases':[]}
def run(*command, **kwargs):
    return subprocess.run([adb,'-s',args.device,*command],check=True,**kwargs)

for phase in ('seed','verify','reopen'):
    command = [sys.executable,str(repo/'tool/build_evaluation.py'),'--mode','upgrade','--phase',phase,'--run-id',args.run_id]
    if args.allow_host_resolve: command.append('--allow-host-resolve')
    subprocess.run(command,cwd=repo,check=True)
    folder = repo/'build/evaluation_artifacts'
    name = f'research-storage-upgrade-{phase}-debug'
    metadata = json.loads((folder/(name+'.json')).read_text(encoding='utf-8'))
    if metadata['applicationId'] != identity: raise RuntimeError('Refusing to install a production/unknown application ID')
    run('install','-r',str(folder/(name+'.apk')),timeout=120)
    run('shell','am','force-stop',identity,timeout=20)
    run('shell','am','start','-n',identity+'/'+metadata['launchActivity'],timeout=20)
    result = None
    deadline = time.monotonic()+120
    while time.monotonic() < deadline:
        probe = subprocess.run([adb,'-s',args.device,'shell','run-as',identity,'cat',f'app_flutter/upgrade_acceptance/{args.run_id}/result-{phase}.json'],capture_output=True,text=True,timeout=15)
        try: candidate = json.loads(probe.stdout)
        except json.JSONDecodeError: candidate = None
        if candidate and candidate.get('runId') == args.run_id and candidate.get('phase') == phase:
            result = candidate; break
        time.sleep(2)
    if not result or not result.get('passed'):
        raise RuntimeError('Native acceptance failed: '+json.dumps(result or {'phase':phase,'reason':'no result before timeout'}))
    report['phases'].append(result)
    report['sourceCommit'] = metadata['sourceCommit']
    run('shell','am','force-stop',identity,timeout=20)
    print(f'Native Android acceptance: {phase} PASS')
report['passed'] = True
report['apiLevel'] = subprocess.check_output([adb,'-s',args.device,'shell','getprop','ro.build.version.sdk'],text=True).strip()
destination = repo/'build/evaluation_artifacts/android-acceptance.json'
destination.write_text(json.dumps(report,indent=2),encoding='utf-8')
print('All native Android phases passed; report:',destination)
