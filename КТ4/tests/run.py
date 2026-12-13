"""End-to-end checks. Run with an absolute classpath for the compiled application."""
from contextlib import closing
import json
import sqlite3
import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
classpath = sys.argv[1]
moment = '2026-12-15T10:30:00+03:00'


def run(*args, error=None):
    p = subprocess.run(['java', '-Dfile.encoding=UTF-8', '-cp', classpath, 'Main', *map(str,args)],
                       capture_output=True, encoding='utf8', errors='replace')
    if error:
        assert p.returncode == 2 and error in p.stderr, (p.returncode,p.stdout,p.stderr)
        return error
    assert p.returncode == 0, p.stderr
    return json.loads(p.stdout)


def check(name, actual, expected):
    if actual != expected:
        raise AssertionError(f'{name}: expected {expected!r}, got {actual!r}')
    print(f'{name} | {actual}', flush=True)


with tempfile.TemporaryDirectory() as tmp:
    file = Path(tmp)/'trial.db'
    def cmd(command,*args,**options):
        return run(command,file,*args,**options)
    def query(sql):
        with closing(sqlite3.connect(file)) as db, db:
            return db.execute(sql).fetchone()[0]
    def measure(id,rule,value,unit,**options):
        return cmd('measure',id,'S3',rule,'E1',value,unit,moment,**options)

    check('T01 init',cmd('init',root/'db'),'ready')
    check('T02 complete',cmd('show','B1')['proposal'],'accepted')
    check('T03 missing',cmd('show','B2')['issues'],[['S3','R1','missing_or_duplicate'],['S3','R2','missing_or_duplicate']])
    check('T04 premature',cmd('approve','B2','E2','PR2',error='Incomplete batch'),'Incomplete batch')
    check('T05 nonfinite',measure('M5','R1','NaN','Ohm',error='Invalid measurement format'),'Invalid measurement format')
    check('T06 lower',measure('M5','R1','0','Ohm')['proposal'],'incomplete')
    check('T07 upper',measure('M6','R2','1000','MOhm')['proposal'],'accepted')
    check('T08 role',cmd('approve','B2','E1','PR2',error='Invalid approver'),'Invalid approver')
    check('T09 rollback',query('SELECT COUNT(*) FROM protocols'),0)
    check('T10 approve',cmd('approve','B2','E2','PR2')['status'],'accepted')
    check('T11 restart',cmd('show','B2')['approval']['id'],'PR2')
    check('T12 duplicate approval',cmd('approve','B2','E2','PR3',error='UNIQUE constraint failed'),'UNIQUE constraint failed')
    check('T13 unknown batch',cmd('show','BX',error='Batch not found'),'Batch not found')
    check('T14 foreign key',measure('M7','RX',1,'V',error='FOREIGN KEY constraint failed'),'FOREIGN KEY constraint failed')
    check('T15 integrity',query('SELECT COUNT(*) FROM pragma_foreign_key_check'),0)
    with closing(sqlite3.connect(file)) as db, db:
        db.execute("UPDATE measurements SET value=11 WHERE id='M1'")
    check('T16 above limit',cmd('show','B1')['issues'],[['S1','R1','nonconformity']])
    check('T17 rejection',cmd('approve','B1','E2','PR1')['status'],'rejected')
    check('T18 saved readings',query('SELECT COUNT(*) FROM measurements'),6)
    with closing(sqlite3.connect(file)) as db, db:
        for sql in (root/'db/queries.sql').read_text(encoding='utf8').split(';'):
            if sql.strip():
                print(db.execute(sql).fetchall(),flush=True)
    fixture = json.loads((root/'src/java/example.json').read_text(encoding='utf8'))
    fixture['measurements'][0]['unit'] = ' '
    bad = Path(tmp)/'blank.json'
    bad.write_text(json.dumps(fixture),encoding='utf8')
    check('T19 blank unit',run(bad,error='Invalid measurement format'),'Invalid measurement format')

