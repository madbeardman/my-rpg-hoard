"""One isolated project per run. Never reset, migrate or seed the working database."""
import argparse
import json
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from concurrency import run_races

ROOT = Path(__file__).resolve().parents[1]
SUITES = {"foundation", "schema", "catalogue", "goals", "lifecycle", "money",
          "digital", "versions", "security"}
VERSIONS = ["20261220000%d00" % i for i in range(1, 6)]


def capture(*args, cwd=None):
    return subprocess.check_output(args, cwd=cwd, text=True, timeout=90).strip()


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def verify():
    project = "hoard-test-" + secrets.token_hex(8)
    db = "supabase_db_" + project
    cli = ["sh", "supabase/local.sh"]
    with tempfile.TemporaryDirectory(prefix="hoard-check-") as directory:
        work = Path(directory)
        folder = work / "supabase"
        folder.mkdir()
        for name in ["migrations", "tests"]:
            shutil.copytree(ROOT / name, folder / name)
        shutil.copy(ROOT / "local.sh", folder)
        config = (ROOT / "config.jsonc").read_text()
        marker = '"project_id": "my-rpg-hoard"'
        require(config.count(marker) == 1, "Expected the standard project configuration")
        (folder / "config.jsonc").write_text(config.replace(marker, f'"project_id": "{project}"'))
        require(project not in capture("docker", "volume", "ls", "-q"), "Unexpected prior volume")
        require(project not in capture("docker", "ps", "-a", "--format", "{{.Names}}"), "Project already exists")
        try:
            # Start/status can print credentials. Never copy their output into CI logs.
            started = subprocess.run(cli + ["start"], cwd=work, stdout=subprocess.PIPE,
                                     stderr=subprocess.STDOUT, text=True, timeout=720)
            if started.returncode:
                for line in started.stdout.splitlines():
                    if re.match(r"^(Applying migration|ERROR:|Error:|failed to start|SQLSTATE)", line):
                        print(line[:240])
                raise RuntimeError("Local start failed. Check Docker, ports, image pulls and migrations.")
            names = capture("docker", "ps", "--filter", "name=" + project,
                            "--format", "{{.Names}}").splitlines()
            require(db in names, "Expected a fresh local database")
            ports = []
            for name in names:
                mapping = json.loads(capture("docker", "inspect", "--format",
                                             "{{json .NetworkSettings.Ports}}", name))
                for bindings in mapping.values():
                    for bind in bindings or []:
                        ports.append((bind["HostIp"], int(bind["HostPort"])))
            require(sorted(ports) == [("127.0.0.1", p) for p in (54321, 54322, 54323)],
                    "Unexpected local exposure")
            print("Verified loopback port bindings", ports, flush=True)
            psql = ["docker", "exec", "-i", db, "psql", "-X", "-qAt", "-v",
                    "ON_ERROR_STOP=1", "-U", "postgres", "-d", "postgres"]
            history = capture(*psql, "-c", "select version from supabase_migrations.schema_migrations order by version")
            require(history.splitlines() == VERSIONS, "Incomplete or unexpected migration history")
            print("Applied", history.splitlines())

            def schema():
                dump = capture("docker", "exec", db, "pg_dump", "-s", "-U", "postgres",
                               "-n", "public", "-n", "hoard_private", "-d", "postgres")
                return re.sub(r"^\\(?:un)?restrict .*$", "", dump, flags=re.M)

            before = schema()
            tests = subprocess.run(cli + ["test"], cwd=work, text=True, stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT, timeout=180)
            print(tests.stdout, flush=True)
            tests.check_returncode()
            for name in SUITES:
                require(re.search(r"/" + name + r"\.test\.sql\s+\.+ ok", tests.stdout),
                        "Missing or incomplete suite " + name)
            require("Result: PASS" in tests.stdout, "Missing pgTAP success")
            require(not capture(*psql, "-c", "select 1 from public.products limit 1"),
                    "pgTAP leaked fixture data")
            run_races(psql)
            require(before == schema(), "Schema changed during testing")
            return before
        finally:
            # The generated project ID was checked against existing containers and volumes.
            # Drop only this invocation's disposable data, even after a failed migration.
            subprocess.run(cli + ["discard-test", project], cwd=work, check=True, timeout=120)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--repeat", action="store_true", help="Compare two independent clean installs")
    args = parser.parse_args()
    actual = {p.name.removesuffix(".test.sql") for p in (ROOT / "tests/database").glob("*.test.sql")}
    require(SUITES <= actual, "Missing database suites: " + str(SUITES - actual))
    baseline = verify()
    if args.repeat:
        require(baseline == verify(), "Independent clean installs differ")
        print("Clean schema dumps match")
