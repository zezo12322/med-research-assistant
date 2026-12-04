"""Format maintained storage boundaries and tests, excluding generated code."""
from pathlib import Path
import os
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
folders = ('lib/core/database', 'lib/core/storage', 'lib/features/auth/providers',
           'lib/features/projects/data/repositories', 'lib/features/export/services', 'lib/features/pilot', 'test_driver', 'test')
files = sorted({str(path.relative_to(root)) for folder in folders for path in (root / folder).rglob('*.dart') if not path.name.endswith('.g.dart')})
files += ['lib/pilot_main.dart', 'lib/main.dart']
dart = os.environ.get('DART_EXECUTABLE') or shutil.which('dart') or 'dart'
sys.exit(subprocess.call([dart, 'format', '--output=none', '--set-exit-if-changed', *files], cwd=root))
