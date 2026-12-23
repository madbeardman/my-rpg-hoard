"""Run only inside verify.py's fresh, disposable local stack."""
import json
import subprocess
import time
from pathlib import Path


def run_races(psql):
    def query(sql):
        return subprocess.run(psql, input=sql, text=True, capture_output=True,
                              check=True, timeout=30).stdout.strip()

    # These sessions need a committed common baseline, unlike pgTAP's rollback fixtures.
    fixtures = Path(__file__).with_name("helpers").joinpath("fixtures.inc").read_text()
    query("begin;\n" + fixtures + "\ncommit;")

    def uid(i):
        return f"22222222-2222-4222-8222-{i:012}"

    def operation(table, number, values=None, action="create"):
        change = {"id": uid(number), "action": action}
        if values:
            change["values"] = values
        if action != "create":
            change["expected_version"] = 1
        return {table: [change]}

    def statement(batch, fn="record_acquisitions"):
        return f"select public.{fn}('{json.dumps(batch)}'::jsonb);"

    def session(label):
        proc = subprocess.Popen(psql, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, text=True)
        proc.stdin.write(f"""set application_name='hoard_{label}';
            set statement_timeout='20s';
            set idle_in_transaction_session_timeout='30s';
            begin;
            set local role authenticated;
            set local request.jwt.claim.sub='{uid(1)}';
        """)
        proc.stdin.flush()
        return proc

    def race(name, first, second, proof):
        left, right = session("first"), session("second")
        try:
            left.stdin.write(first + "\n")
            left.stdin.flush()
            if not left.stdout.readline().startswith("["):
                raise RuntimeError(f"{name}: first write failed")
            right.stdin.write(second + "\ncommit;\n")
            right.stdin.flush()
            # An observer proves both backends overlapped. No timing-only race assertions.
            deadline = time.monotonic() + 12
            while time.monotonic() < deadline:
                if query("""select exists (
                    select from pg_stat_activity a, pg_stat_activity b
                    where a.application_name='hoard_first' and b.application_name='hoard_second'
                      and a.pid = any(pg_blocking_pids(b.pid)))""") == "t":
                    break
                time.sleep(0.05)
            else:
                raise RuntimeError(f"{name}: did not observe blocking")
            left.communicate("commit;\n", timeout=20)
            _, error = right.communicate(timeout=20)
            if left.returncode or right.returncode != 3 or "Invalid change, inaccessible record or stale version" not in error:
                raise RuntimeError(f"{name}: unexpected transaction results {error}")
            if query(proof) != "t":
                raise RuntimeError(f"{name}: inconsistent final state")
            print(f"PASS {name} (blocking observed, loser rejected, final state verified)")
        finally:
            for proc in (left, right):
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()

    def fulfil(number):
        return statement({
            **operation("entitlements", 55, {"state": "fulfilled"}, "update"),
            **operation("holdings", number, {"state": "owned", "release_id": uid(42),
                                            "entitlement_id": uid(55)})})

    race("entitlement", fulfil(301), fulfil(302),
         """select count(*)=1 and bool_and(e.state='fulfilled' and h.state='owned')
            from public.entitlements e join public.holdings h on h.entitlement_id=e.id""")

    def refund(number):
        return statement(operation("refunds", number, {
            "purchase_id": uid(50), "refunded_on": "2026-01-01", "amount": 20}))

    race("refund limit", refund(303), refund(304),
         "select count(*)=2 and sum(amount)=25 from public.refunds")

    def update(note):
        return statement(operation("discoveries", 57, {"notes": note}, "update"), "save_discoveries")

    race("same expected version", update("first"), update("second"),
         "select count(*)=1 and bool_and(version=2 and notes='first') from public.discoveries")

    query(f"""begin; set local role authenticated; set local request.jwt.claim.sub='{uid(1)}';
          {statement(operation('purchases', 305))} commit;""")
    race("parent deletion", statement(operation("purchases", 305, action="delete")),
         statement(operation("purchase_items", 306, {"purchase_id": uid(305), "product_id": uid(20)})),
         f"""select deleted_at is not null and not exists (
                select from public.purchase_items where purchase_id='{uid(305)}')
             from public.purchases where id='{uid(305)}'""")
