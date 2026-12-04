"""Build and identify synthetic-only Android APKs from an isolated source copy."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

parser = argparse.ArgumentParser()
parser.add_argument('--mode', choices=('pilot', 'upgrade'), required=True)
parser.add_argument('--phase', choices=('seed', 'verify', 'reopen'))
parser.add_argument('--run-id')
parser.add_argument('--allow-host-resolve', action='store_true', help='Resolve dependencies only in the disposable source copy on a different host SDK')
args = parser.parse_args()
if args.mode == 'upgrade' and (not args.phase or not args.run_id or not re.fullmatch(r'[a-zA-Z0-9_-]{1,80}', args.run_id)):
    parser.error('Upgrade mode requires --phase and a unique alphanumeric/hyphen run ID')
repo = Path(__file__).resolve().parents[1]
subprocess.run([sys.executable, str(repo/'tool/prepare_evaluation_build.py'),'--mode',args.mode],cwd=repo,check=True)
source = repo/'build/evaluation_source'/args.mode
if os.environ.get('DART_EXECUTABLE') and os.environ.get('FLUTTER_TOOLS_SNAPSHOT'):
    flutter = [os.environ['DART_EXECUTABLE'],os.environ['FLUTTER_TOOLS_SNAPSHOT']]
else:
    flutter = [shutil.which('flutter') or 'flutter']
subprocess.run([*flutter,'pub','get',*(() if args.allow_host_resolve else ('--enforce-lockfile',))],cwd=source,check=True)
target = 'lib/pilot_main.dart' if args.mode == 'pilot' else 'test_driver/native_upgrade_main.dart'
defines = ['--dart-define=SYNTHETIC_PILOT_BUILD=true'] if args.mode == 'pilot' else [f'--dart-define=UPGRADE_PHASE={args.phase}',f'--dart-define=UPGRADE_RUN_ID={args.run_id}']
subprocess.run([*flutter,'build','apk','--debug','--no-pub','--target-platform=android-arm64,android-x64','-t',target,*defines],cwd=source,check=True)
apk = source/'build/app/outputs/flutter-apk/app-debug.apk'
sdk = Path(os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT') or '')
tools = list((sdk/'build-tools').glob('*/aapt*'))
tools = [path for path in tools if path.name in ('aapt','aapt.exe')]
if not tools: raise RuntimeError('Android aapt is required to verify the APK identity before distribution')
aapt = max(tools,key=lambda path: tuple(int(part) for part in re.findall(r'\d+',path.parent.name)))
badging = subprocess.check_output([str(aapt),'dump','badging',str(apk)],text=True,encoding='utf-8',errors='replace')
identity = re.search(r"package: name='([^']+)'",badging)
activity = re.search(r"launchable-activity: name='([^']+)'",badging)
expected = 'com.medresearch.assistant.' + ('pilot' if args.mode == 'pilot' else 'upgradetest')
if identity is None or identity.group(1) != expected or activity is None:
    raise RuntimeError('Unexpected APK identity or launch activity; refusing to distribute it')
output = repo/'build/evaluation_artifacts'
output.mkdir(parents=True,exist_ok=True)
name = 'research-assistant-pilot-debug' if args.mode == 'pilot' else f'research-storage-upgrade-{args.phase}-debug'
destination = output/(name+'.apk')
shutil.copyfile(apk,destination)
commit = subprocess.check_output(['git','rev-parse','HEAD'],cwd=repo,text=True).strip()
dirty = bool(subprocess.check_output(['git','status','--porcelain'],cwd=repo).strip())
metadata = {'applicationId':expected,'launchActivity':activity.group(1),'mode':args.mode,'phase':args.phase,'runId':args.run_id,'debugSigned':True,'syntheticOnly':True,'sourceCommit':os.environ.get('GITHUB_SHA') or commit,'uncommittedChanges':dirty,'sha256':hashlib.sha256(destination.read_bytes()).hexdigest(),'file':destination.name}
(output/(name+'.json')).write_text(json.dumps(metadata,indent=2),encoding='utf-8')
print(json.dumps(metadata,indent=2))
