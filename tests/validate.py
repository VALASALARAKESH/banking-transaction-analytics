"""Local SQLite structural/functional smoke tests. Not PostgreSQL or decimal-engine certification."""
from pathlib import Path
import json,re,sqlite3
from decimal import Decimal
ROOT=Path(__file__).resolve().parents[1]

def split_sql(path):
    clean=re.sub(r'--[^\n]*','',path.read_text())
    return [x.strip() for x in clean.split(';') if x.strip()]

def connect():
    original=(ROOT/'sql/schema.sql').read_text()
    # SQLite cannot ADD FOREIGN KEY via ALTER TABLE. Move exact clauses into CREATE statements.
    fks=re.findall(r'ALTER TABLE "(\w+)"\s+ADD (FOREIGN KEY[^;]+);',original,re.S)
    ddl=re.sub(r'ALTER TABLE "\w+"\s+ADD FOREIGN KEY[^;]+;','',original,flags=re.S)
    for t in {x[0] for x in fks}:
        clauses=[x[1] for x in fks if x[0]==t]
        pattern=r'(CREATE TABLE "'+t+r'" \([\s\S]*?)(\n\);)'
        ddl=re.sub(pattern,lambda m:m[1]+',\n'+',\n'.join(clauses)+m[2],ddl)
    db=sqlite3.connect(':memory:');db.execute('PRAGMA foreign_keys=ON');db.executescript(ddl)
    db.executescript((ROOT/'sql/sample_data.sql').read_text());return db

def main():
    db=connect();model=json.loads((ROOT/'model/schema.json').read_text()); tables={t['id']:t for t in model['tables']}
    expected=set()
    for r in model['relationships']:
        st,tt=tables[r['sourceTableId']],tables[r['targetTableId']]
        sc=next(f['name'] for f in st['fields'] if f['id']==r['sourceFieldId']);tc=next(f['name'] for f in tt['fields'] if f['id']==r['targetFieldId'])
        expected.add((st['name'],sc,tt['name'],tc))
    actual=set(); column_count=0
    for t in tables.values():
        fields=db.execute(f'PRAGMA table_info({t["name"]})').fetchall();column_count+=len(fields)
        assert [f[1] for f in fields]==[f['name'] for f in t['fields']]
        for f,j in zip(fields,t['fields']):
            typ=f[2].replace('INTEGER','INT').replace('VARCHAR(255)','VARCHAR')
            assert typ==j['type'],(f,j)
            assert bool(f[3])==not_nullable(j) and bool(f[5])==j['isPrimary']
        actual.update((t['name'],f[3],f[2],f[4]) for f in db.execute(f'PRAGMA foreign_key_list({t["name"]})'))
    assert actual==expected and len(actual)==18 and column_count==88
    assert not db.execute('PRAGMA foreign_key_check').fetchall()
    queries=[db.execute(q).fetchall() for q in split_sql(ROOT/'sql/analytics_queries.sql')]
    checks=[db.execute(q).fetchall() for q in split_sql(ROOT/'sql/quality_checks.sql')]
    assert len(queries)==10 and len(checks)==10 and all(not x for x in checks)
    assert queries[0]==[('2026-01-01',1,110),('2026-01-02',1,240),('2026-01-03',1,300)]
    assert queries[3]==[('Retail',410),('VIP',240)]
    assert queries[5]==[('2026-01-01',1600),('2026-01-02',2040),('2026-01-03',2400)]
    assert queries[6]==[(2400,)] and queries[9]==[(5,1,20.0)]
    # Independently check sample monetary multiplication with Decimal.
    for table,base,converted in [('fact_transaction','original_amount','usd_amount'),('fact_account_balance_daily','balance_amount','balance_usd_amount')]:
        for a,b,r in db.execute(f'SELECT {base},{converted},exchange_rate_to_usd FROM {table}'):
            assert (Decimal(str(a))*Decimal(str(r))).quantize(Decimal('0.0001'))==Decimal(str(b))
    # Prove checks can catch duplicates and wrong FX; rollback injected errors.
    qs=split_sql(ROOT/'sql/quality_checks.sql')
    db.execute('UPDATE fact_transaction SET transaction_id=\'TX001\' WHERE transaction_dim_key=2');assert db.execute(qs[0]).fetchall();db.rollback()
    db.execute('UPDATE fact_transaction SET usd_amount=999 WHERE transaction_dim_key=1');assert db.execute(qs[6]).fetchall();db.rollback()
    out={'engine':'SQLite (adapted original DDL; not PostgreSQL)','tables':len(tables),'columns':column_count,'foreign_keys':len(actual),'analytics_queries_passed':len(queries),'quality_checks_passed':len(checks),'negative_tests_passed':2,'completed_volume_usd':sum(x[2] for x in queries[0]),'query_results':queries,'notes':'Synthetic dataset; Decimal cross-check on sample values only.'}
    print(json.dumps(out,indent=2));return out

def not_nullable(j):return not j['isNullable']
if __name__=='__main__':main()
