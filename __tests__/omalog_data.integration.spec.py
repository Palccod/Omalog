#!/usr/bin/env python3

import json
import os
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest.mock import patch


REPOSITORY_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPOSITORY_ROOT))

import omalog_data  # noqa: E402


class TodayDataIntegrationTest(unittest.TestCase):
    def test_keeps_today_activity_from_long_not_afk_event_crossing_midnight(
        self,
    ):
        with tempfile.TemporaryDirectory() as temporary_directory:
            data_home = Path(temporary_directory)
            self._create_database(data_home)

            environment = os.environ.copy()
            environment["XDG_DATA_HOME"] = str(data_home)
            completed = subprocess.run(
                [sys.executable, str(REPOSITORY_ROOT / "omalog_data.py"), "today"],
                cwd=REPOSITORY_ROOT,
                env=environment,
                check=True,
                capture_output=True,
                text=True,
            )
            result = json.loads(completed.stdout)

            self.assertEqual(2 * 60 * 60, result["active_secs"])
            self.assertEqual(
                [{"name": "Alacritty", "duration_secs": 30 * 60}],
                result["top_apps"],
            )

    def test_keeps_today_activity_without_sqlite_json1(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            data_home = Path(temporary_directory)
            self._create_database(data_home)

            with patch.dict(os.environ, {"XDG_DATA_HOME": str(data_home)}):
                omalog_data._conn = None
                omalog_data._HAS_JSON1 = False
                try:
                    result = omalog_data.cmd_today()
                finally:
                    if omalog_data._conn is not None:
                        omalog_data._conn.close()
                    omalog_data._conn = None
                    omalog_data._HAS_JSON1 = None

            self.assertEqual(2 * 60 * 60, result["active_secs"])
            self.assertEqual("Alacritty", result["top_apps"][0]["name"])

    def _create_database(self, data_home: Path) -> None:
        database_path = (
            data_home / "activitywatch" / "aw-server-rust" / "sqlite.db"
        )
        database_path.parent.mkdir(parents=True)

        local_midnight = datetime.now().astimezone().replace(
            hour=0, minute=0, second=0, microsecond=0
        )
        not_afk_start = local_midnight - timedelta(hours=12)
        not_afk_end = local_midnight + timedelta(hours=2)
        window_start = local_midnight + timedelta(hours=1)
        window_end = window_start + timedelta(minutes=30)

        with sqlite3.connect(database_path) as connection:
            connection.executescript(
                """
                CREATE TABLE buckets (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT UNIQUE NOT NULL,
                    type TEXT NOT NULL,
                    client TEXT NOT NULL,
                    hostname TEXT NOT NULL,
                    created TEXT NOT NULL,
                    data_deprecated TEXT DEFAULT '{}',
                    data TEXT NOT NULL DEFAULT '{}'
                );
                CREATE TABLE events (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    bucketrow INTEGER NOT NULL,
                    starttime INTEGER NOT NULL,
                    endtime INTEGER NOT NULL,
                    data TEXT NOT NULL,
                    FOREIGN KEY (bucketrow) REFERENCES buckets(id)
                );
                """
            )
            connection.executemany(
                """
                INSERT INTO buckets (id, name, type, client, hostname, created)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                [
                    (
                        1,
                        "aw-watcher-afk_test",
                        "afkstatus",
                        "awatcher",
                        "test",
                        datetime.now(timezone.utc).isoformat(),
                    ),
                    (
                        2,
                        "aw-watcher-window_test",
                        "currentwindow",
                        "awatcher",
                        "test",
                        datetime.now(timezone.utc).isoformat(),
                    ),
                ],
            )
            connection.executemany(
                """
                INSERT INTO events (bucketrow, starttime, endtime, data)
                VALUES (?, ?, ?, ?)
                """,
                [
                    (
                        1,
                        self._nanoseconds(not_afk_start),
                        self._nanoseconds(not_afk_end),
                        json.dumps({"status": "not-afk"}),
                    ),
                    (
                        2,
                        self._nanoseconds(window_start),
                        self._nanoseconds(window_end),
                        json.dumps({"app": "Alacritty", "title": "Omalog test"}),
                    ),
                ],
            )

    @staticmethod
    def _nanoseconds(value: datetime) -> int:
        return int(value.astimezone(timezone.utc).timestamp() * 1_000_000_000)


if __name__ == "__main__":
    unittest.main()
