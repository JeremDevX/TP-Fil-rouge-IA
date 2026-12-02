from contextlib import closing
from datetime import datetime, timezone

import duckdb
import pytest

from ingestion.load_referentiels import COLUMNS, load_referentiels


def test_batch_replay_and_rollback(tmp_path):
    for table, columns in COLUMNS.items():
        (tmp_path / f"{table}.csv").write_text(",".join(columns) + "\n", encoding="utf-8")
    path = tmp_path / "contrats.csv"
    row = '0007,,auto,"champ, brut",,,,,\n'
    header = path.read_text()
    path.write_text(header + row * 2)

    with closing(duckdb.connect()) as db:
        versions = """
            SELECT count(*), count(enregistre_le) FROM bronze.referentiels_imports WHERE referentiel = 'contrats'
        """
        load_referentiels(db, tmp_path)
        assert db.execute("SELECT count(DISTINCT enregistre_le) FROM bronze.referentiels_imports").fetchone() == (1,)
        load_referentiels(db, tmp_path)
        assert db.execute("SELECT id_contrat, id_assure, formule FROM bronze.contrats").fetchall() == [
            ("0007", "", "champ, brut"), ("0007", "", "champ, brut"),
        ]
        assert db.execute(versions).fetchone() == (1, 1)

        path.write_text(header + row)
        last = tmp_path / "enquetes.csv"
        valid_header = last.read_text()
        last.write_text(valid_header + "valeur-confidentielle,champ-manquant\n")
        with pytest.raises(ValueError, match="enquetes.csv") as failure:
            load_referentiels(db, tmp_path)
        assert "valeur-confidentielle" not in str(failure.value)
        counts = "SELECT count(*), count(DISTINCT _source_sha256) FROM bronze.contrats"
        assert db.execute(counts).fetchone() == (2, 1)
        assert db.execute(versions).fetchone() == (1, 1)

        last.write_text(valid_header)
        load_referentiels(db, tmp_path)
        assert db.execute(counts).fetchone() == (3, 2)
        assert db.execute(versions).fetchone() == (2, 2)


def test_current_export_accepts_empty_versions_and_ignores_replays(tmp_path):
    for table, columns in COLUMNS.items():
        (tmp_path / f"{table}.csv").write_text(",".join(columns) + "\n", encoding="utf-8")
    path = tmp_path / "contrats.csv"
    header = path.read_text(encoding="utf-8")
    first = header + "0007,,auto,standard,,,,,\n"
    revised = header + "0008,,auto,standard,,,,,\n"
    current_contracts = """
        SELECT id_contrat FROM bronze.contrats
        WHERE _source_sha256 = (
            SELECT _source_sha256 FROM bronze.referentiels_imports
            WHERE referentiel = 'contrats'
            ORDER BY ordre_import DESC LIMIT 1
        )
    """
    with closing(duckdb.connect()) as db:
        for content, expected in [
            (first, [("0007",)]),
            (header, []),
            (revised, [("0008",)]),
            (first, [("0008",)]),
            (header, [("0008",)]),
        ]:
            path.write_text(content, encoding="utf-8")
            load_referentiels(db, tmp_path)
            assert db.execute(current_contracts).fetchall() == expected

        assert db.execute("SELECT count(*) FROM bronze.contrats").fetchone() == (2,)


def test_legacy_export_is_dated_only_when_replayed_as_current(tmp_path):
    for table, columns in COLUMNS.items():
        (tmp_path / f"{table}.csv").write_text(",".join(columns) + "\n", encoding="utf-8")
    path = tmp_path / "contrats.csv"
    archived = path.read_text(encoding="utf-8")
    current = archived + "0007,,auto,standard,,,,,\n"
    dates = """
        SELECT enregistre_le FROM bronze.referentiels_imports
        WHERE referentiel = 'contrats' ORDER BY ordre_import
    """

    with closing(duckdb.connect()) as db:
        load_referentiels(db, tmp_path)
        path.write_text(current, encoding="utf-8")
        load_referentiels(db, tmp_path)
        db.execute("ALTER TABLE bronze.referentiels_imports DROP COLUMN enregistre_le")

        path.write_text(archived, encoding="utf-8")
        load_referentiels(db, tmp_path)
        assert db.execute(dates).fetchall() == [(None,), (None,)]

        path.write_text(current, encoding="utf-8")
        before_replay = datetime.now(timezone.utc)
        load_referentiels(db, tmp_path)
        archived_date, current_date = (row[0] for row in db.execute(dates).fetchall())
        assert archived_date is None
        assert before_replay <= current_date <= datetime.now(timezone.utc)

        load_referentiels(db, tmp_path)
        assert db.execute(dates).fetchall() == [(None,), (current_date,)]
