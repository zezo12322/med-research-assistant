"""Narrow repository guardrails; not a medical-data or complete secret scanner."""

from pathlib import Path
import re
import subprocess
import sys


def main():
    root = Path(__file__).resolve().parents[1]
    paths = subprocess.check_output(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"],
        cwd=root,
    ).decode("utf-8").split("\0")
    data_extensions = {".csv", ".tsv", ".db", ".sqlite", ".sqlite3", ".isar", ".dcm", ".dicom"}
    key_extensions = {".pem", ".p12", ".pfx", ".jks", ".keystore"}
    patterns = {
        "private key": re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----"),
        "GitHub token": re.compile(rb"(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{60,})"),
        "AWS access key ID": re.compile(rb"(?:AKIA|ASIA)[A-Z0-9]{16}"),
    }
    problems = []
    checked = 0
    for relative in sorted(set(paths)):
        if not relative:
            continue
        path = root / relative
        if not path.is_file():
            continue
        checked += 1
        suffix = path.suffix.lower()
        synthetic_fixture = relative.startswith("test/fixtures/synthetic/")
        if suffix in key_extensions or (suffix in data_extensions and not synthetic_fixture):
            problems.append((relative, "restricted data/credential file type"))
        if any(part.lower() in {"patient_data", "exports"} for part in Path(relative).parts):
            problems.append((relative, "local data directory"))
        if path.name.startswith(".env") and path.name != ".env.example":
            problems.append((relative, "environment file"))
        content = path.read_bytes()
        for label, pattern in patterns.items():
            if pattern.search(content):
                problems.append((relative, "possible " + label))
    if problems:
        # Never print matching values, file contents or raw clinical data.
        for relative, reason in problems:
            print(f"{relative}: {reason}")
        return 1
    print(f"Repository hygiene: checked {checked} files; selected guardrails passed.")
    print("This does not establish absence of medical data or other secrets.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
