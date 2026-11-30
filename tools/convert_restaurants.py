"""把录店表（CSV 或 data/restaurants.xlsx）转换成 Supabase 导入 SQL，并校验格式。

用法：
  python tools/convert_restaurants.py data/restaurants.xlsx                       只检查
  python tools/convert_restaurants.py data/restaurants.xlsx supabase/seed/restaurants.sql

xlsx 需要 openpyxl：pip install openpyxl
"""
import csv
import json
import re
import sys

DAY = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '日': 7, '天': 7}
KEYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']

# 表里的写法 → 数据库 cuisine 代码 / 模板下拉选项
CUISINE = {
    '中餐': 'chinese', '日料': 'japanese', '韩餐': 'korean',
    '东南亚': 'southeast_asian', '东南亚菜': 'southeast_asian',
    '印度/南亚': 'south_asian', '印度菜': 'south_asian',
    '中东': 'middle_eastern', '中东菜': 'middle_eastern',
    '汉堡/西餐': 'western', '西餐': 'western',
    '披萨/意餐': 'italian', '咖啡/早午餐': 'cafe', '咖啡简餐': 'cafe',
    '甜品/饮品': 'dessert', '其他': 'other',
}
LABEL = {'chinese': '中餐', 'japanese': '日料', 'korean': '韩餐', 'southeast_asian': '东南亚',
         'south_asian': '印度/南亚', 'middle_eastern': '中东', 'western': '汉堡/西餐',
         'italian': '披萨/意餐', 'cafe': '咖啡/早午餐', 'dessert': '甜品/饮品', 'other': '其他'}


def parse_days(spec):
    if spec == '每天':
        return set(range(1, 8))
    days = set()
    for part in spec.split('、'):
        if part in ('周末', '工作日'):
            days.update({6, 7} if part == '周末' else range(1, 6))
            continue
        m = re.fullmatch(r'周([一二三四五六日])(?:至周([一二三四五六日]))?', part)
        if not m:
            raise ValueError(f'看不懂的日子：{part}')
        a = DAY[m[1]]
        b = DAY[m[2]] if m[2] else a
        days.update(range(a, b + 1))
    return days


def parse_hours(text):
    """'周一至周五 11:00–15:00、17:00–22:00，周六休息' → {mon: [[...]], ...}"""
    result = {k: [] for k in KEYS}
    seen = set()
    # App 生成的写法："次日 02:00" 表示营业到第二天凌晨，"其余休息" 表示没写到的日子不营业
    text = text.replace('次日', '').replace('次日 ', '')
    for clause in re.split(r'[，,；;]', text.strip()):
        clause = clause.strip()
        if not clause or clause in ('其余休息', '其他时间休息'):
            continue
        m = re.fullmatch(r'(\S+?)\s*(休息|(?:\d{1,2}:\d{2}\s*[–\-~]\s*\d{1,2}:\d{2}[、/]?)+)', clause)
        if not m:
            raise ValueError(f'看不懂的营业时间：{clause}')
        days = parse_days(m[1])
        if days & seen:
            raise ValueError(f'有日子重复了：{clause}')
        seen |= days
        ranges = [] if m[2] == '休息' else [
            [f'{int(a):02d}:{b}', f'{int(c):02d}:{d}']
            for a, b, c, d in re.findall(r'(\d{1,2}):(\d{2})\s*[–\-~]\s*(\d{1,2}):(\d{2})', m[2])
        ]
        for d in days:
            result[KEYS[d - 1]] = ranges
    return result


def sql(value):
    if value is None or value == '':
        return 'null'
    if isinstance(value, bool):
        return 'true' if value else 'false'
    if isinstance(value, (int, float)):
        return repr(value)
    return "'" + str(value).replace("'", "''") + "'"


def read_rows(src):
    if src.endswith('.xlsx'):
        from openpyxl import load_workbook
        ws = load_workbook(src, data_only=True)['店铺']
        values = list(ws.iter_rows(values_only=True))
        headers = [str(h) for h in values[0]]

        def cell(v):
            if v is None:
                return ''
            if hasattr(v, 'strftime'):
                return v.strftime('%Y-%m-%d')
            if isinstance(v, float) and v.is_integer():
                return str(int(v))
            return str(v)
        return [dict(zip(headers, map(cell, row))) for row in values[1:] if row[0]]
    return list(csv.DictReader(open(src, encoding='utf-8-sig')))


def main(src, dst):
    rows = read_rows(src)
    out, problems = [], []
    for i, r in enumerate(rows, start=2):
        name = r['店名*'].strip()
        try:
            cuisine = CUISINE[r['菜系*'].strip()]
            hours = parse_hours(r['营业时间']) if r['营业时间'].strip() else None
            price = float(r['人均 (AUD)*'])
            lat, lng = float(r['纬度*']), float(r['经度*'])
            assert -38.2 < lat < -37.5 and 144.5 < lng < 145.5, '坐标不在墨尔本'
            assert 0 < price < 200, '人均不在合理范围'
        except Exception as e:  # noqa: BLE001
            problems.append(f'第 {i} 行 {name}：{e}')
            continue
        out.append(dict(name=name, price=price, cuisine=cuisine, area=r['区域*'].strip(),
                        deal=r['折扣/特价'].strip(), deal_hours=r['折扣时段'].strip(),
                        student=r['学生折扣'].strip(), hours_text=r['营业时间'].strip(),
                        hours=hours, address=r['地址'].strip(), lat=lat, lng=lng,
                        tram=r['免费电车区'].strip() == '是', place_id=r['Google place_id'].strip(),
                        verified=r['最后核实'].strip(), notes=r['备注'].strip()))
    return out, problems


if __name__ == '__main__':
    data, problems = main(sys.argv[1], None)
    print(json.dumps({'ok': len(data), 'problems': problems}, ensure_ascii=False, indent=1))


# ---- 人工确认过的修正（2026-11-30） ----
RENAME = {
    'Xiao pingguo Cafe 小苹果酒馆 ｜ 酒吧 ｜ Late Night CBD｜马来西亚美食 早上8 点到凌晨1点｜':
        'Xiao Pingguo Cafe 小苹果酒馆',
}
# 表里写的"西餐"，但其实是意餐 / 披萨，归到 App 的"披萨/意餐"分类
ITALIAN = {"Papa Gino's", 'D.O.C Pizza & Mozzarella Bar - Carlton', 'Pizza Pizza Pizza',
           'Seasons Provedore', 'University Cafe'}


def apply_fixes(data):
    for r in data:
        r['name'] = RENAME.get(r['name'], r['name'])
        if r['name'] in ITALIAN:
            r['cuisine'] = 'italian'
    return data


# 菜单备注里记录资料来源的内容（"Mentioned in 85 reviews"、"Google Maps 24条评价提及" 等）
# 只留在 Excel 里给你参考，不导入 App。
SOURCE_NOTE = re.compile(r'review|mention|highlighted|listed under|praised|google|评价|评论|点评', re.IGNORECASE)


def read_menu(src, restaurant_names):
    """读取 xlsx 的「菜单」页。返回 (菜品列表, 问题列表)。CSV 没有菜单页时返回空。"""
    if not src.endswith('.xlsx'):
        return [], []
    from openpyxl import load_workbook
    wb = load_workbook(src, data_only=True)
    if '菜单' not in wb.sheetnames:
        return [], []
    dishes, problems, order = [], [], {}
    for i, row in enumerate(wb['菜单'].iter_rows(min_row=2, values_only=True), start=2):
        shop, name, price, signature, note = (list(row) + [None] * 5)[:5]
        if not shop and not name:
            continue
        name = str(name or '').strip()
        if '示范行' in name:
            continue
        shop = RENAME.get(str(shop).strip(), str(shop).strip())
        if shop not in restaurant_names:
            problems.append(f'菜单第 {i} 行：店铺页里没有「{shop}」')
            continue
        if not name:
            problems.append(f'菜单第 {i} 行：菜名是空的')
            continue
        try:
            price = None if price in (None, '') else float(price)
            assert price is None or 0 < price < 200
        except (ValueError, AssertionError):
            problems.append(f'菜单第 {i} 行：价格「{price}」不对')
            continue
        order[shop] = order.get(shop, 0) + 1
        dishes.append(dict(shop=shop, name=name[:60], price=price,
                           signature=str(signature or '').strip() == '是',
                           note=_public_note(note), sort=order[shop]))
    return dishes, problems


def _public_note(note):
    text = str(note or '').strip()
    return '' if SOURCE_NOTE.search(text) else text[:120]


def menu_sql(dishes):
    if not dishes:
        return []
    rows = ',\n'.join(
        f"  ({sql(d['shop'])}, {sql(d['name'])}, "
        f"{sql(d['price']) + '::numeric' if d['price'] is not None else 'null::numeric'}, "
        f"{sql(d['signature'])}, {sql(d['note'])}::text, {d['sort']})"
        for d in dishes)
    return [
        '',
        '-- 菜单（需要先运行 migrations/0004_reviews_menu.sql）',
        'insert into public.menu_items (restaurant_id, name, price, is_signature, note, sort_order)',
        'select r.id, v.name, v.price, v.is_signature, v.note, v.sort_order',
        'from (values',
        rows,
        ') as v(restaurant_name, name, price, is_signature, note, sort_order)',
        'join public.restaurants r on r.name = v.restaurant_name',
        'on conflict (restaurant_id, name) do update set',
        '  price = excluded.price, is_signature = excluded.is_signature,',
        '  note = excluded.note, sort_order = excluded.sort_order;',
        '',
        'select count(*) as total_menu_items from public.menu_items;',
    ]


def write_sql(data, dst, dishes=()):
    cols = ('name, price_per_person, cuisine, area, deal, deal_hours, student_deal, '
            'opening_hours_text, opening_hours, address, lat, lng, free_tram_zone, '
            'google_place_id, verified_at, notes')
    lines = [
        '-- BrokeBites 店铺数据（由 tools/convert_restaurants.py 从录店表生成）',
        '-- 在 Supabase SQL Editor 里整段运行。可以重复运行：同名的店会被更新，不会重复插入。',
        '',
        'create unique index if not exists restaurants_name_key on public.restaurants (name);',
        '',
        f'insert into public.restaurants ({cols}) values',
    ]
    values = []
    for r in data:
        values.append('  (' + ', '.join([
            sql(r['name']), sql(r['price']), sql(r['cuisine']), sql(r['area']),
            sql(r['deal']), sql(r['deal_hours']), sql(r['student']), sql(r['hours_text']),
            sql(json.dumps(r['hours'], ensure_ascii=False)) + '::jsonb' if r['hours'] else 'null',
            sql(r['address']), sql(r['lat']), sql(r['lng']), sql(r['tram']),
            sql(r['place_id']), sql(r['verified']) + '::date' if r['verified'] else 'null',
            sql(r['notes']),
        ]) + ')')
    lines.append(',\n'.join(values))
    updates = [c.strip() for c in cols.split(',') if c.strip() != 'name']
    lines.append('on conflict (name) do update set\n  ' +
                 ',\n  '.join(f'{c} = excluded.{c}' for c in updates) + ';')
    lines.append('')
    lines.append('select count(*) as total_restaurants from public.restaurants;')
    lines.extend(menu_sql(list(dishes)))
    open(dst, 'w', encoding='utf-8').write('\n'.join(lines) + '\n')


if __name__ == '__main__' and len(sys.argv) > 2 and sys.argv[2].endswith('.sql'):
    rows, errs = main(sys.argv[1], None)
    rows = apply_fixes(rows)
    dishes, menu_errs = read_menu(sys.argv[1], {r['name'] for r in rows})
    if errs or menu_errs:
        sys.exit('\n'.join(errs + menu_errs))
    write_sql(rows, sys.argv[2], dishes)
    print(f'wrote {len(rows)} restaurants and {len(dishes)} dishes to {sys.argv[2]}')
