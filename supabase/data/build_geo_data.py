"""Build the address data for T-Store from public sources.

Inputs (download into one folder, pass it as the first argument):
  countries.csv, states.csv  https://github.com/dr5hn/countries-states-cities-database (csv/)
  csv-cities.csv.gz          same project, latest release assets
  csv-postcodes.csv.gz       same project, latest release assets (Pakistan postal codes)
  countryinfo.txt            https://github.com/google/libaddressinput (testdata/)

Outputs (in this folder):
  address_data.sql   countries (with postal-code formats), states/provinces and
                     Pakistani postal codes; run it in the Supabase SQL editor
  geo_cities.csv     all cities and towns; import it into the geo_cities table

Licences: countries-states-cities-database is ODbL (attribution required),
libaddressinput is Apache 2.0, the postal codes come from GeoNames (CC BY 4.0).
Run: python build_geo_data.py <download folder>
"""
import csv, gzip, json, os, sys, unicodedata

SRC = sys.argv[1]
OUT = os.path.dirname(os.path.abspath(__file__))
DOMESTIC = 'PK'


def fold(text):
    """Lower case without accents, for searching (e.g. 'Muzaffarābād' -> 'muzaffarabad')."""
    return ''.join(c for c in unicodedata.normalize('NFKD', text) if not unicodedata.combining(c)).lower().strip()


def sql(value):
    if value is None or value == '':
        return 'null'
    if isinstance(value, bool):
        return 'true' if value else 'false'
    if isinstance(value, int):
        return str(value)
    return "'" + str(value).replace("'", "''") + "'"


# ---------------------------------------------------------------- read
countries = list(csv.DictReader(open(f'{SRC}/countries.csv', encoding='utf-8', newline='')))
states = list(csv.DictReader(open(f'{SRC}/states.csv', encoding='utf-8', newline='')))
with gzip.open(f'{SRC}/csv-cities.csv.gz', 'rt', encoding='utf-8', newline='') as fh:
    cities = [c for c in csv.DictReader(fh) if c['state_id'] and c['type'] != 'abandoned']
with gzip.open(f'{SRC}/csv-postcodes.csv.gz', 'rt', encoding='utf-8', newline='') as fh:
    pk_codes = [p for p in csv.DictReader(fh) if p['country_code'] == DOMESTIC and p['state_id']]

info = {}
for line in open(f'{SRC}/countryinfo.txt', encoding='utf-8'):
    if '=' in line:
        key, value = line.split('=', 1)
        info[key] = json.loads(value)

state_ids_with_cities = {c['state_id'] for c in cities}
states = [s for s in states if s['id'] in state_ids_with_cities]
state_by_id = {s['id']: s for s in states}

# ---------------------------------------------------------------- countries
# Postal-code format per country from Google's address data. Countries
# without a format (e.g. UAE) have no postal codes: the field is hidden.
country_rows = []
for c in countries:
    data = info.get(f"data/{c['iso2']}", {})
    regex = data.get('zip')
    example = (data.get('zipex') or '').split(',')[0] or None
    country_rows.append((int(c['id']), c['name'], c['iso2'], c['phonecode'] or None, regex, example))

# ---------------------------------------------------------------- states
# Postal-code prefixes per state where Google's data has them (US, Canada, ...).
state_rows = []
for s in states:
    country = info.get(f"data/{s['country_code']}", {})
    prefix = None
    keys = country.get('sub_keys', '').split('~') if country.get('sub_zips') else []
    if keys and s['iso2'] in keys:
        prefix = country['sub_zips'].split('~')[keys.index(s['iso2'])] or None
    state_rows.append((int(s['id']), int(s['country_id']), s['name'], s['iso2'] or None, prefix))

# ---------------------------------------------------------------- cities
city_rows = [[int(c['id']), int(c['state_id']), c['name'].strip(), fold(c['name'])] for c in cities]

# Pakistani towns missing from the city list but present in the postal-code
# list (with their province) are added, e.g. Taxila.
pk_known = {(row[1], row[3]) for row in city_rows if state_by_id.get(str(row[1]), {}).get('country_code') == DOMESTIC}
EXTRA_PK = ['Taxila', 'Kamoke', 'Daska', 'Gojra', 'Muridke', 'Sambrial', 'Haripur', 'Jaranwala',
            'Arifwala', 'Burewala', 'Chishtian', 'Hasilpur', 'Kamalia', 'Kot Addu', 'Wazirabad',
            'Tando Adam', 'Tando Allahyar', 'Shahdadkot', 'Umerkot', 'Hub']
next_id = 9_000_000
for town in EXTRA_PK:
    match = next((p for p in pk_codes if fold(p['locality_name']) == fold(town)), None)
    if match and (int(match['state_id']), fold(town)) not in pk_known and \
            not any(r[3] == fold(town) and r[1] == int(match['state_id']) for r in city_rows):
        city_rows.append([next_id, int(match['state_id']), town, fold(town)])
        next_id += 1

# Pakistani cities: the 2-digit postal ranges of their localities
# (Lahore -> 54, Karachi -> 74/75, ...), so a code from another city is refused.
def prefixes_for(name, state_id):
    folded = fold(name)
    found = {p['code'][:2] for p in pk_codes
             if int(p['state_id']) == state_id and
             (fold(p['locality_name']) == folded or fold(p['locality_name']).startswith(folded + ' '))}
    return '|'.join(sorted(found))

for row in city_rows:
    state = state_by_id.get(str(row[1]))
    row.append(prefixes_for(row[2], row[1]) if state and state['country_code'] == DOMESTIC else '')

# ---------------------------------------------------------------- write
with open(f'{OUT}/geo_cities.csv', 'w', encoding='utf-8', newline='') as fh:
    w = csv.writer(fh)
    w.writerow(['id', 'state_id', 'name', 'search_name', 'postal_prefixes'])
    w.writerows(sorted(city_rows))

def insert(table, columns, rows, chunk=500, key='id'):
    """Insert or update (never truncate: addresses refer to these tables)."""
    cols = [c.strip() for c in columns.split(',')]
    if key:
        update = ', '.join(f'{c} = excluded.{c}' for c in cols if c != key)
        tail = f' on conflict ({key}) do update set {update}'
        out = []
    else:
        tail = ''
        out = [f'delete from public.{table};']
    for i in range(0, len(rows), chunk):
        values = ',\n'.join('(' + ', '.join(sql(v) for v in r) + ')' for r in rows[i:i + chunk])
        out.append(f'insert into public.{table} ({columns}) values\n{values}{tail};')
    return '\n'.join(out)

with open(f'{OUT}/address_data.sql', 'w', encoding='utf-8', newline='\n') as fh:
    fh.write('-- T-Store address data: countries, states/provinces and Pakistani postal codes.\n')
    fh.write('-- Generated by supabase/data/build_geo_data.py. Run AFTER setup.sql section 8.\n')
    fh.write('-- Data: countries-states-cities-database (ODbL), Google libaddressinput (Apache 2.0),\n')
    fh.write('-- GeoNames postal codes (CC BY 4.0).\n\n')
    fh.write('begin;\n')
    fh.write(insert('geo_countries', 'id, name, iso2, phone_code, postal_regex, postal_example', country_rows) + '\n')
    fh.write(insert('geo_states', 'id, country_id, name, code, postal_prefix', state_rows) + '\n')
    pk_rows = [(p['code'], int(p['state_id']), p['locality_name']) for p in pk_codes]
    fh.write(insert('geo_pk_postcodes', 'code, state_id, locality', pk_rows, key=None) + '\n')
    fh.write('commit;\n')

print(f'countries {len(country_rows)}, states {len(state_rows)}, cities {len(city_rows)}, PK postcodes {len(pk_codes)}')
print('added PK towns', [r[2] for r in city_rows if r[0] >= 9_000_000])
for name in ['Lahore', 'Karachi', 'Rawalpindi', 'Islamabad', 'Peshawar', 'Quetta', 'Multan', 'Taxila']:
    hits = [r for r in city_rows if r[2] == name and state_by_id.get(str(r[1]), {}).get('country_code') == DOMESTIC]
    print(name, [(state_by_id[str(r[1])]['name'], r[4]) for r in hits])
print('sizes', {f: os.path.getsize(f'{OUT}/{f}') for f in ['geo_cities.csv', 'address_data.sql']})
