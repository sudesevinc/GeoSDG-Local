import re, pathlib, collections, json, hashlib, statistics
from shapely.geometry import shape, Point
from shapely import wkt
BASE=pathlib.Path(__file__).resolve().parents[1]
seed=(BASE/'sql/02_seed_data.sql').read_text()
def split_top(s):
    out=[]; buf=''; depth=0; q=False; i=0
    while i<len(s):
        c=s[i]
        if c=="'":
            if q and i+1<len(s) and s[i+1]=="'": buf+="''"; i+=2; continue
            q=not q; buf+=c; i+=1; continue
        if not q:
            if c=='(': depth+=1
            elif c==')': depth-=1
            elif c==',' and depth==0: out.append(buf.strip()); buf=''; i+=1; continue
        buf+=c; i+=1
    if buf.strip(): out.append(buf.strip())
    return out
def val(x):
    x=x.strip()
    if x.startswith("'") and x.endswith("'"): return x[1:-1].replace("''", "'")
    if x.upper()=='NULL': return None
    if x.startswith('ST_GeomFromText('): return x
    try: return float(x) if '.' in x else int(x)
    except: return x
rows={}
for line in seed.splitlines():
    m=re.match(r'INSERT INTO (\w+) \((.*?)\) VALUES \((.*)\);$',line)
    if not m: continue
    table=m.group(1); cols=[x.strip() for x in m.group(2).split(',')]; vals=[val(x) for x in split_top(m.group(3))]
    if len(cols)!=len(vals): raise ValueError(f'Column-value mismatch: {table} {len(cols)} {len(vals)}')
    rows.setdefault(table,[]).append(dict(zip(cols,vals)))
counts={k:len(v) for k,v in rows.items()}
expected={'administrative_unit':387,'sdg_indicator':210,'data_source':211,'stakeholder':220,'observation_measurement':735,'citizen_observation':260,'decision_action':215}
assert counts==expected, (counts, expected)
# FK checks
fks=[('observation_measurement','unit_id','administrative_unit','unit_id'),('observation_measurement','indicator_id','sdg_indicator','indicator_id'),('observation_measurement','source_id','data_source','source_id'),('citizen_observation','stakeholder_id','stakeholder','stakeholder_id'),('citizen_observation','unit_id','administrative_unit','unit_id'),('citizen_observation','indicator_id','sdg_indicator','indicator_id'),('decision_action','unit_id','administrative_unit','unit_id'),('decision_action','indicator_id','sdg_indicator','indicator_id'),('decision_action','created_by','stakeholder','stakeholder_id'),('administrative_unit','boundary_source_id','data_source','source_id')]
for t,c,rt,rc in fks:
    refs={r[rc] for r in rows[rt]}; missing=[r.get(c) for r in rows[t] if r.get(c) is not None and r.get(c) not in refs]
    assert not missing, (t,c,missing[:5])
# Unique keys
for t,c in [('sdg_indicator','indicator_code'),('stakeholder','email_sha256')]:
    v=[r[c] for r in rows[t]]
    assert len(set(v))==len(v), f'duplicate {t}.{c}'
assert all(len(r['email_sha256'])==64 for r in rows['stakeholder'])
assert sum(r['indicator_scope']=='UN Official' for r in rows['sdg_indicator'])==10
assert sum(r['indicator_scope']=='Local Extension' for r in rows['sdg_indicator'])==200
assert sum(r.get('boundary_source_id')==211 for r in rows['administrative_unit'])==177
assert sum(r.get('boundary_source_id') is None for r in rows['administrative_unit'])==210
# GeoJSON checks
units=json.loads((BASE/'data/global_admin_units_demo.geojson').read_text())['features']
obs=json.loads((BASE/'data/citizen_observations_demo.geojson').read_text())['features']
ne=json.loads((BASE/'data/naturalearth_countries_reference.geojson').read_text())['features']
assert len(units)==210 and len(obs)==260 and len(ne)==177
unit_geoms={f['properties']['unit_id']:shape(f['geometry']) for f in units}
outside=0
for f in obs:
    g=shape(f['geometry']); uid=f['properties']['unit_id']
    if not unit_geoms[uid].contains(g): outside+=1
assert outside==0
ne_invalid=sum(1 for f in ne if not shape(f['geometry']).is_valid)
assert ne_invalid==0
# Validate WKT geometries for the 177 Natural Earth rows embedded in SQL.
embedded_ne=[r for r in rows['administrative_unit'] if r.get('boundary_source_id')==211]
embedded_invalid=0
for r in embedded_ne:
    match=re.search(r"ST_GeomFromText\('(.+)', 4326\)", r['geom'])
    if not match or not wkt.loads(match.group(1)).is_valid:
        embedded_invalid += 1
assert embedded_invalid==0
# Insights that can be independently computed from synthetic rows
u={r['unit_id']:r for r in rows['administrative_unit']}; src={r['source_id']:r for r in rows['data_source']}; ind={r['indicator_id']:r for r in rows['sdg_indicator']}
q2=collections.defaultdict(lambda:{'fine':[],'coarse':[]})
for m in rows['observation_measurement']:
    if ind[m['indicator_id']]['indicator_code']=='11.3.1' and m['period_end']=='2025-01-01':
        res=src[m['source_id']]['spatial_resolution_m']
        if res<=38:q2[m['unit_id']]['fine'].append(m['measured_value'])
        if res>=90:q2[m['unit_id']]['coarse'].append(m['measured_value'])
pairs=[]
for uid,d in q2.items():
    if d['fine'] and d['coarse']:
        fine=statistics.mean(d['fine']); coarse=statistics.mean(d['coarse'])
        pairs.append((coarse-fine,u[uid]['name'],fine,coarse))
q4=[m for m in rows['observation_measurement'] if ind[m['indicator_id']]['indicator_code']=='11.3.1' and m['period_end']=='2025-01-01' and src[m['source_id']]['spatial_resolution_m']<=38 and m['measured_value']>1.5]
status_counts=collections.Counter(r['status'] for r in rows['decision_action'])
report={
 'table_counts':counts,'total_core_rows':sum(counts.values()),'fk_issues':0,'duplicate_unique_values':0,'natural_earth_country_rows_in_postgis_admin_table':177,
 'stakeholder_sha256_length':64,'indicator_scope':dict(collections.Counter(r['indicator_scope'] for r in rows['sdg_indicator'])),
 'geojson_features':{'synthetic_admin_units':len(units),'synthetic_citizen_observations':len(obs),'naturalearth_reference':len(ne)},
 'citizen_observations_outside_assigned_demo_extent':outside,
 'naturalearth_geojson_invalid_geometries':ne_invalid,
 'embedded_naturalearth_sql_invalid_geometries':embedded_invalid,
 'q2_city_pairs':len(pairs),'q2_largest_resolution_difference':sorted(pairs,reverse=True)[:5],
 'q4_demo_alert_rows_over_1_5':len(q4),'q4_demo_alert_units':len(set(r['unit_id'] for r in q4)),
 'q7_decision_action_status_counts':dict(status_counts),
 'note':'Static file-level validation only; not executed against a live PostgreSQL/PostGIS server.'
}
(BASE/'docs/validation_summary.json').write_text(json.dumps(report,indent=2,ensure_ascii=False))
(BASE/'docs/validation_summary.txt').write_text('GeoSDG-Local static validation summary\n\n'+json.dumps(report,indent=2,ensure_ascii=False)+'\n\nNo live PostgreSQL/PostGIS server was available; execute sql/01_schema.sql through sql/04_quality_checks.sql to confirm server-side behavior.\n')
print(json.dumps(report,indent=2,ensure_ascii=False))
