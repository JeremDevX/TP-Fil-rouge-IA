import json
import subprocess
import sys
from contextlib import closing
from pathlib import Path

import duckdb
import pytest


def test_referentiels_courants_apres_reprise(tmp_path):
    project = Path(__file__).resolve().parents[1] / "dbt" / "maa"
    database = str(tmp_path / "maa.duckdb")
    (tmp_path / "profiles.yml").write_text(
        "maa:\n  target: dev\n  outputs:\n    dev:\n      type: duckdb\n"
        f"      path: {json.dumps(database)}\n",
        encoding="utf-8",
    )
    dbt_run = [
        sys.executable, "-B", str(Path(sys.executable).with_name("dbt")),
        "--no-send-anonymous-usage-stats", "--log-path", str(tmp_path / "logs"),
        "run", "--project-dir", str(project), "--profiles-dir", str(tmp_path),
        "--target-path", str(tmp_path / "target"), "--select", "stg_assures", "stg_enquetes",
    ]
    with closing(duckdb.connect(database)) as db:
        db.execute("""
            CREATE SCHEMA bronze;
            CREATE TABLE bronze.assures (
                id_assure VARCHAR, sexe VARCHAR, date_naissance VARCHAR, code_postal VARCHAR,
                zone VARCHAR, csp VARCHAR, date_adhesion VARCHAR, _source_sha256 VARCHAR NOT NULL
            );
            CREATE TABLE bronze.enquetes (
                id_sinistre VARCHAR, date_ouverture VARCHAR, date_cloture VARCHAR,
                conclusion VARCHAR, _source_sha256 VARCHAR NOT NULL
            );
            INSERT INTO bronze.assures (_source_sha256) VALUES ('ancienne');
            INSERT INTO bronze.enquetes (_source_sha256) VALUES ('ancienne');
        """)

    assert subprocess.run(dbt_run, capture_output=True, timeout=30).returncode == 0
    count_assures = "SELECT count(*) FROM silver.stg_assures"
    count_enquetes = "SELECT count(*) FROM silver.stg_enquetes"
    with closing(duckdb.connect(database)) as db:
        assert db.execute(count_assures).fetchone() == (1,)
        assert db.execute(count_enquetes).fetchone() == (1,)
        db.execute("""
            CREATE TABLE bronze.referentiels_imports (
                referentiel VARCHAR NOT NULL, _source_sha256 VARCHAR NOT NULL, ordre_import BIGINT NOT NULL,
                PRIMARY KEY (referentiel, _source_sha256)
            );
            INSERT INTO bronze.referentiels_imports VALUES ('contrats', 'suivie', 1), ('prestataires', 'suivie', 2);
        """)

    assert subprocess.run(dbt_run, capture_output=True, timeout=30).returncode == 0
    with closing(duckdb.connect(database)) as db:
        assert db.execute(count_assures).fetchone() == (1,)
        assert db.execute(count_enquetes).fetchone() == (1,)
        db.execute("INSERT INTO bronze.enquetes (_source_sha256) VALUES ('autre')")
        with pytest.raises(duckdb.InvalidInputException, match="Relancez ingestion/load_referentiels.py"):
            db.execute(count_enquetes)

        db.execute("INSERT INTO bronze.referentiels_imports VALUES ('enquetes', 'autre', 3)")
        assert db.execute(count_enquetes).fetchone() == (1,)
        db.execute("INSERT INTO bronze.referentiels_imports VALUES ('enquetes', 'vide', 4)")
        assert db.execute(count_enquetes).fetchone() == (0,)
