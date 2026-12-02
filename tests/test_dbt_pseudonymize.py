import json
import os
import subprocess
import sys
from contextlib import closing
from hashlib import sha256
from pathlib import Path
from uuid import uuid4

import duckdb
import pytest


def test_dbt_reads_salt_without_exposing_it(tmp_path):
    project = Path(__file__).resolve().parents[1] / "dbt" / "maa"
    salt_file = tmp_path / "sel d'essai.txt"
    marker = uuid4().hex
    salt_file.write_text(marker + "\n", encoding="utf-8")
    (tmp_path / "profiles.yml").write_text(
        'maa:\n  target: dev\n  outputs:\n    dev:\n      type: duckdb\n      path: ":memory:"\n',
        encoding="utf-8",
    )
    target = tmp_path / "target"
    logs = tmp_path / "logs"
    result = subprocess.run(
        [
            str(Path(sys.executable).with_name("dbt")),
            "--no-send-anonymous-usage-stats", "--no-use-colors", "--write-json",
            "--log-level-file", "debug", "--log-path", str(logs),
            "compile", "--inline", """select {{ pseudonymize("'assure-de-test'") }} as cle""",
            "--project-dir", str(project), "--profiles-dir", str(tmp_path),
            "--target-path", str(target),
        ],
        env={**os.environ, "MAA_PSEUDO_SALT": marker, "MAA_PSEUDO_SALT_FILE": str(salt_file)},
        capture_output=True,
        text=True,
        timeout=30,
    )
    if result.returncode != 0:
        pytest.fail("La compilation de la pseudonymisation a échoué.", pytrace=False)

    run = json.loads((target / "run_results.json").read_text(encoding="utf-8"))
    sql = run["results"][0]["compiled_code"]
    artifacts = (
        (target / "manifest.json").read_text(encoding="utf-8"),
        (logs / "dbt.log").read_text(encoding="utf-8"),
    )
    if any(marker in text for text in (sql, result.stdout, result.stderr, *artifacts)):
        pytest.fail("Le témoin de sel apparaît dans une sortie de dbt.", pytrace=False)

    with closing(duckdb.connect()) as database:
        actual = database.execute(sql).fetchone()[0]
    if actual != sha256(f"{marker}|assure-de-test".encode()).hexdigest():
        pytest.fail("Le hachage ne correspond pas au sel lu par DuckDB.", pytrace=False)
