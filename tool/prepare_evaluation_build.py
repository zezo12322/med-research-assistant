"""Prepare an isolated Android source copy; never change the normal app ID.

Only Git-listed source files are copied. Runtime data, Git credentials, caches,
signing keys, generated reports and native test binaries are excluded.
"""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument('--mode', choices=('pilot', 'upgrade'), required=True)
args = parser.parse_args()
repo = Path(__file__).resolve().parents[1]
build_root = (repo / 'build/evaluation_source').resolve()
target = (build_root / args.mode).resolve()
assert target.is_relative_to(build_root) and target != build_root
target.mkdir(parents=True, exist_ok=True)
files = subprocess.check_output(['git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z'], cwd=repo).decode('utf-8').split('\0')
allowed = []
for relative in sorted(set(filter(None, files))):
    path = repo / relative
    if not path.is_file() or relative.startswith(('build/', 'android/build/', '.git/')):
        continue
    if path.suffix.lower() in {'.isar', '.db', '.csv', '.dcm', '.dll', '.pem', '.jks', '.keystore'}:
        continue
    if not path.resolve().is_relative_to(repo):
        raise RuntimeError('Source symlink escapes repository')
    destination = (target / relative).resolve()
    assert destination.is_relative_to(target)
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(path, destination)
    allowed.append(relative)
generated = [
    'lib/core/database/secure_payload.g.dart',
    'lib/features/projects/data/models/project_model.g.dart',
    'lib/features/projects/data/models/form_field_model.g.dart',
    'lib/features/projects/data/models/patient_entry_model.g.dart',
    'lib/features/projects/data/models/field_value_model.g.dart',
]
for relative in generated:
    source = repo / relative
    if not source.is_file(): raise RuntimeError('Run Isar code generation in the repository before preparing an evaluation build')
    destination = target / relative
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, destination)
gradle = target / 'android/app/build.gradle.kts'
source = gradle.read_text(encoding='utf-8')
identity = 'com.medresearch.assistant.' + ('pilot' if args.mode == 'pilot' else 'upgradetest')
source, count = re.subn(r'applicationId\s*=\s*"com\.medresearch\.assistant"', f'applicationId = "{identity}"', source)
if count != 1:
    raise RuntimeError('Unexpected Android application ID; source copy was not built')
gradle.write_text(source, encoding='utf-8', newline='\n')
manifest = target / 'android/app/src/main/AndroidManifest.xml'
source = manifest.read_text(encoding='utf-8')
label = 'Synthetic Research Pilot' if args.mode == 'pilot' else 'Synthetic Upgrade Test'
source, count = re.subn(r'android:label="Med Research Assistant"', f'android:label="{label}"', source)
if count != 1: raise RuntimeError('Unexpected app label')
manifest.write_text(source, encoding='utf-8', newline='\n')
# Bound disposable build memory on developer machines and CI runners.
properties = target / 'android/gradle.properties'
source = properties.read_text(encoding='utf-8')
source = re.sub(r'^org\.gradle\.jvmargs=.*$', 'org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=1024m -XX:+HeapDumpOnOutOfMemoryError', source, flags=re.MULTILINE)
# All current plugins compile against AndroidX. Avoid rewriting Flutter's large
# engine JARs with Jetifier (which exhausted the bounded CI heap).
source = re.sub(r'^android\.enableJetifier=.*$', 'android.enableJetifier=false', source, flags=re.MULTILINE)
source += '\norg.gradle.workers.max=2\n'
properties.write_text(source, encoding='utf-8', newline='\n')
(target / 'evaluation-build.json').write_text(json.dumps({'mode':args.mode,'applicationId':identity,'syntheticOnly':True,'sourceFiles':len(allowed)},indent=2),encoding='utf-8')
print(json.dumps({'directory':str(target),'applicationId':identity,'sourceFiles':len(allowed)}))
