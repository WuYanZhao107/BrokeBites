"""把 Supabase 里最新的店铺和菜单同步回录店表（data/restaurants.xlsx）。

用法（在项目根目录 D:\\BrokeBites 运行）：
  python tools/sync_from_supabase.py            预览：只列出会改什么，不动文件
  python tools/sync_from_supabase.py --write    写入录店表（先自动备份）
  python tools/sync_from_supabase.py --write --prune
                                                 另外删掉"表里有、数据库里没有"的店和菜

推荐流程：先同步 → 在 Excel 里改 → 用 convert_restaurants.py 生成 SQL 导入。
这样在 Supabase 里改过的内容、网站推荐上线的新店，都不会在下次导入时被旧数据覆盖。

规则：
- 同名的店 / 同一家店的同名菜：用数据库里的值覆盖表里的值
- 数据库里有、表里没有：加到表的末尾
- 表里有、数据库里没有（还没导入，或在数据库里删掉了）：默认保留并列出来；加 --prune 才删
- 菜单备注里记录资料来源的内容（"Mentioned in 85 reviews" 等）不会导入 App，同步时保留表里原有的

需要 openpyxl：pip install openpyxl。密钥从项目根目录的 env.json 读取。
"""
import argparse
import datetime as dt
import json
import shutil
import sys
import urllib.error
import urllib.request
from copy import copy
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from convert_restaurants import LABEL, RENAME, SOURCE_NOTE, parse_hours  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
XLSX = ROOT / 'data' / 'restaurants.xlsx'
ENV = ROOT / 'env.json'

SHOP_HEADERS = ['店名*', '人均 (AUD)*', '菜系*', '区域*', '折扣/特价', '折扣时段', '学生折扣',
                '营业时间', '地址', '纬度*', '经度*', '免费电车区', 'Google place_id', '最后核实', '备注']
MENU_HEADERS = ['店名*', '菜名*', '价格 (AUD)', '招牌', '备注']
DAY_NAMES = ['周一', '周二', '周三', '周四', '周五', '周六', '周日']
DAY_KEYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']


# ---------------------------------------------------------------------------
# 读数据库
# ---------------------------------------------------------------------------

def fetch(table, query):
    env = json.loads(ENV.read_text(encoding='utf-8'))
    url = f"{env['SUPABASE_URL'].rstrip('/')}/rest/v1/{table}?{query}"
    req = urllib.request.Request(url, headers={
        'apikey': env['SUPABASE_ANON_KEY'],
        'Accept': 'application/json',
        # 一次最多取 10000 行
        'Range': '0-9999',
    })
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read().decode('utf-8'))
    except urllib.error.HTTPError as e:
        sys.exit(f'读取 {table} 失败（{e.code}）：{e.read().decode("utf-8", "replace")[:200]}')
    except urllib.error.URLError as e:
        sys.exit(f'连不上 Supabase：{e.reason}')


# ---------------------------------------------------------------------------
# 数据库的一行 → 表格的一行
# ---------------------------------------------------------------------------

def hours_text(text, hours):
    """优先用数据库里的营业时间文字；它解析不出和数据库一样的结果时，按结构化数据重新生成。"""
    if text:
        try:
            if hours is None or _normalise(parse_hours(text)) == _normalise(hours):
                return text
        except ValueError:
            pass
    return hours_to_text(hours) if hours else (text or '')


def _normalise(hours):
    return {k: [list(r) for r in (hours or {}).get(k) or []] for k in DAY_KEYS}


def hours_to_text(hours):
    """{'mon': [['11:00','21:00']], ...} → '周一至周五 11:00–21:00，周六、周日 10:00–22:00'"""
    groups = {}  # 时间段文字 → 哪几天
    for i, key in enumerate(DAY_KEYS, start=1):
        ranges = (hours or {}).get(key) or []
        if ranges:
            text = '、'.join(f'{a}–{b}' for a, b in ranges)
            groups.setdefault(text, []).append(i)
    clauses = []
    for text, days in groups.items():
        clauses.append(f'{_days_label(days)} {text}')
    return '，'.join(clauses)


def _days_label(days):
    """[1,2,3,4,5,7] → '周一至周五、周日'"""
    if len(days) == 7:
        return '每天'
    runs = []
    for d in days:
        if runs and d == runs[-1][1] + 1:
            runs[-1][1] = d
        else:
            runs.append([d, d])
    parts = []
    for a, b in runs:
        if a == b:
            parts.append(DAY_NAMES[a - 1])
        elif b == a + 1:
            parts += [DAY_NAMES[a - 1], DAY_NAMES[b - 1]]
        else:
            parts.append(f'{DAY_NAMES[a - 1]}至{DAY_NAMES[b - 1]}')
    return '、'.join(parts)


def shop_row(r):
    verified = r.get('verified_at')
    return [
        r['name'],
        _num(r.get('price_per_person')),
        LABEL.get(r.get('cuisine'), '其他'),
        r.get('area') or 'CBD',
        r.get('deal') or None,
        r.get('deal_hours') or None,
        r.get('student_deal') or None,
        hours_text(r.get('opening_hours_text'), r.get('opening_hours')) or None,
        r.get('address') or None,
        r.get('lat'),
        r.get('lng'),
        '是' if r.get('free_tram_zone') else '否',
        r.get('google_place_id') or None,
        dt.date.fromisoformat(verified) if verified else None,
        r.get('notes') or None,
    ]


def dish_row(d, shop_name, old):
    old_note = old[4] if old else None
    note = d.get('note') or None
    # 表里原来的资料来源备注不会导入 App，同步时保留
    if not note and old_note and SOURCE_NOTE.search(str(old_note)):
        note = old_note
    old_sig = old[3] if old else None
    # 不是招牌时沿用表里原来的写法（空着或"否"）
    signature = '是' if d.get('is_signature') else (old_sig if old_sig in (None, '', '否') else None)
    return [shop_name, d['name'], _num(d.get('price')), signature, note]


def _norm(v):
    """比较用：空值、日期时间、整数小数的不同写法视为相同。"""
    if v in (None, ''):
        return None
    if isinstance(v, dt.datetime):
        return v.date()
    if isinstance(v, (int, float)):
        return round(float(v), 7)
    if isinstance(v, str):
        try:
            return round(float(v), 7)
        except ValueError:
            return v.strip()
    return v


def _num(v):
    if v is None:
        return None
    f = float(v)
    return int(f) if f.is_integer() else f


# ---------------------------------------------------------------------------
# 写回表格
# ---------------------------------------------------------------------------

def sync_sheet(ws, headers, key_of, db_rows, prune):
    """把 db_rows（键 → 一行的值）合并进 ws。返回 (更新, 新增, 只在表里的键)。"""
    actual = [c.value for c in ws[1]][:len(headers)]
    if actual != headers:
        sys.exit(f'「{ws.title}」页的表头和预期不一样，先别动表头：{actual}')

    existing = []  # (行号, 键)
    for row in ws.iter_rows(min_row=2):
        values = [c.value for c in row[:len(headers)]]
        if any(v not in (None, '') for v in values):
            existing.append((row[0].row, key_of(values), values))

    updated, only_in_sheet, seen = 0, [], set()
    for row_no, key, values in existing:
        if key in db_rows:
            new = db_rows[key](values)
            changed = [(col, v) for col, (v, old) in enumerate(zip(new, values), start=1)
                       if _norm(v) != _norm(old)]
            if changed:
                updated += 1
                for col, v in changed:
                    ws.cell(row=row_no, column=col).value = v
            seen.add(key)
        elif '示范行' not in str(values[1] or ''):
            only_in_sheet.append((row_no, key))

    if prune:
        for row_no, _ in sorted(only_in_sheet, reverse=True):
            ws.delete_rows(row_no)

    # 新的行接在最后一行有内容的行后面，样式照第 2 行
    last = 1
    for row in ws.iter_rows(min_row=2):
        if any(c.value not in (None, '') for c in row[:len(headers)]):
            last = row[0].row
    added = 0
    for key, build in db_rows.items():
        if key in seen:
            continue
        last += 1
        added += 1
        for col, v in enumerate(build(None), start=1):
            cell = ws.cell(row=last, column=col)
            cell.value = v
            template = ws.cell(row=2, column=col)
            if template.has_style:
                cell._style = copy(template._style)
    return updated, added, [k for _, k in only_in_sheet], last


def extend_validations(ws, last_row):
    """表变长时，把下拉 / 校验的范围跟着拉长。"""
    for dv in ws.data_validations.dataValidation:
        ranges = []
        for rng in str(dv.sqref).split():
            col_start, rest = rng.split(':') if ':' in rng else (rng, rng)
            col = ''.join(ch for ch in col_start if ch.isalpha())
            end = int(''.join(ch for ch in rest if ch.isdigit()))
            ranges.append(f'{col}2:{col}{max(end, last_row + 100)}')
        dv.sqref = ' '.join(ranges)


def add_menu_shop_dropdown(ws_menu, shop_last_row, menu_last_row):
    """openpyxl 读不了 Excel 的跨表下拉扩展，这里重新加上"店名从店铺页里选"。"""
    from openpyxl.worksheet.datavalidation import DataValidation
    dv = DataValidation(
        type='list',
        formula1=f"'店铺'!$A$2:$A${max(300, shop_last_row + 100)}",
        allow_blank=True,
        showErrorMessage=True,
        error='请从下拉列表选择店铺页里已有的店名',
        promptTitle='店名',
        prompt='从店铺页里已有的店选',
    )
    dv.add(f'A2:A{max(502, menu_last_row + 200)}')
    ws_menu.add_data_validation(dv)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--write', action='store_true', help='写入录店表（默认只预览）')
    ap.add_argument('--prune', action='store_true', help='删掉表里有、数据库里没有的店和菜')
    args = ap.parse_args()

    from openpyxl import load_workbook

    shops = fetch('restaurants', 'select=*&order=created_at.asc')
    dishes = fetch('menu_items', 'select=*&order=sort_order.asc')
    name_of = {s['id']: s['name'] for s in shops}
    print(f'数据库里有 {len(shops)} 家店、{len(dishes)} 道菜')

    wb = load_workbook(XLSX)
    ws_shop, ws_menu = wb['店铺'], wb['菜单']

    def shop_key(values):
        name = str(values[0] or '').strip()
        return RENAME.get(name, name)

    db_shops = {s['name']: (lambda _old, s=s: shop_row(s)) for s in shops}
    s_upd, s_add, s_only, s_last = sync_sheet(ws_shop, SHOP_HEADERS, shop_key, db_shops, args.prune)

    def menu_key(values):
        return (shop_key(values), str(values[1] or '').strip())

    db_dishes = {}
    for d in dishes:
        shop = name_of.get(d['restaurant_id'])
        if shop:
            db_dishes[(shop, d['name'])] = (
                lambda old, d=d, shop=shop: dish_row(d, shop, old))
    m_upd, m_add, m_only, m_last = sync_sheet(ws_menu, MENU_HEADERS, menu_key, db_dishes, args.prune)

    print(f'店铺：更新 {s_upd} 家，新增 {s_add} 家')
    print(f'菜单：更新 {m_upd} 道，新增 {m_add} 道')
    only_shops = [k for k in s_only if k]
    only_dishes = [k for k in m_only if k[1] and '示范行' not in k[1]]
    if only_shops or only_dishes:
        verb = '已删除' if args.prune else '保留了（加 --prune 可删除）'
        print(f'表里有、数据库里没有的，{verb}：')
        for k in only_shops:
            print(f'  店：{k}')
        for shop, dish in only_dishes:
            print(f'  菜：{shop} · {dish}')

    if not args.write:
        print('\n这是预览，录店表没有改动。确认后加 --write 再运行一次。')
        return

    extend_validations(ws_shop, s_last)
    extend_validations(ws_menu, m_last)
    add_menu_shop_dropdown(ws_menu, s_last, m_last)

    stamp = dt.datetime.now().strftime('%Y%m%d-%H%M%S')
    backup = XLSX.with_name(f'restaurants.before-sync-{stamp}.xlsx')
    shutil.copy2(XLSX, backup)
    try:
        wb.save(XLSX)
    except PermissionError:
        sys.exit('保存失败：先关掉 Excel 里打开的 restaurants.xlsx 再运行')
    print(f'\n已写入 {XLSX.name}（原文件备份为 {backup.name}）')


if __name__ == '__main__':
    main()
