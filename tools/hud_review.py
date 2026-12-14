"""Portable, keyboard accessible comparison of unaltered Godot frames."""
import base64
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PHOTOS = ROOT/'screenshots'/'hud'
MODES = [
    ('a', 'А', 'Сдержанный'),
    ('b', 'Б', 'Рябина'),
    ('c', 'В', 'Погружение'),
]
SCENES = [
    ('shelf', 'У полки', 'Паста фузилли стоит 12 ₽. Как быстро удаётся найти цену и нужную кнопку?'),
    ('hall', 'Торговый зал', 'До открытия магазина. Посмотрите, сколько места осталось для вывесок и полок.'),
    ('dock', 'Разгрузка', 'В коробке шесть разных товаров. Первым достанете лимонад.'),
    ('stock', 'Выкладка', 'В коробке шесть пачек хлопьев. Левой кнопкой можно выложить одну на полку.'),
    ('wrong', 'Чужая полка', 'Хлопья и молоко стоят одинаково. Подсказка помогает заметить ошибку.'),
    ('queue', 'Очередь', 'На кассе ждут трое. В режиме «Погружение» длину очереди видно по самим покупателям.'),
    ('scan', 'Сканирование', 'На мониторе уже 8 ₽ за лимонад. Следующей нужно пробить бутылку воды за 6 ₽.'),
    ('pay', 'Оплата', 'К оплате 14 ₽. До нажатия E на счету магазина остаётся 872 ₽.'),
]

def uri(p):
    return 'data:image/png;base64,'+base64.b64encode(p.read_bytes()).decode('ascii')

def radio(name, key, title, checked):
    return f'<input type="radio" name="{name}" id="{key}" aria-label="{title}" {"checked" if checked else ""}>'

def build():
    fields = ''.join(radio('look',k,name,i==0) for i,(k,letter,name) in enumerate(MODES))
    fields += ''.join(radio('scene',k,name,i==0) for i,(k,name,_) in enumerate(SCENES))
    styles = ''.join(f'<label for="{k}"><b>{letter}</b>{name}</label>' for k,letter,name in MODES)
    views = ''.join(f'<label for="{k}">{name}</label>' for k,name,_ in SCENES)
    css,body = [],[]
    for k,_,_ in MODES+SCENES:
        css.append(f'#{k}:checked~nav [for={k}]{{color:white;background:#742733}}')
        css.append(f'#{k}:focus-visible~nav [for={k}]{{outline:3px solid #518b83;outline-offset:2px}}')
    for k,name,note in SCENES:
        css.append(f'#{k}:checked~section.{k}{{display:block}}')
        group = []
        for m,_,mode in MODES:
            css.append(f'#{m}:checked~section.{k} .{m}{{display:block}}')
            url = uri(PHOTOS/f'{k}_{m}.png')
            group.append(f'<img class="{m}" width="1600" height="900" alt="{name}. {mode}" src="{url}">')
        body.append(f'<section class="{k}"><figure>{"".join(group)}</figure><p>{note}</p></section>')
    return f"""<!doctype html>
<html lang="ru"><head><meta charset="utf-8"><title>Рябина · Интерфейс в игре</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
*{{box-sizing:border-box}}body{{background:#f8f6f1;margin:0;color:#282725;font:16px/1.45 system-ui,sans-serif}}
main{{margin:auto;max-width:1640px;padding:12px clamp(10px,2.4vw,36px)}}
header,nav,nav label,footer{{display:flex;align-items:center}}
header,footer{{justify-content:space-between;gap:12px;flex-wrap:wrap}}
header{{border-bottom:1px solid #d8d1c6;padding-bottom:10px}}
header img{{display:block;width:130px}}small,footer{{font-size:14px;color:#62584f}}
nav{{gap:6px;flex-wrap:wrap;justify-content:center}}.modes{{margin:13px 0 8px}}
label{{cursor:pointer;padding:7px 15px;gap:10px;border-radius:6px;user-select:none;font-size:15px}}
label:hover{{background:#e8e2d9}}.modes label{{background:#ece7df;font-weight:600;font-size:16px}}
b{{font:italic bold 21px Georgia,serif}}.angles{{margin-bottom:10px;gap:3px}}
.angles label{{padding:5px 11px}}input{{position:absolute;opacity:0;width:1px;height:1px}}
section,figure img{{display:none}}figure{{margin:0}}figure img{{width:100%;height:auto;max-height:calc(100vh - 242px);min-height:220px;object-fit:contain;cursor:zoom-in}}
p{{margin:10px 0 14px;text-align:center}}footer{{border-top:1px solid #d8d1c6;padding:10px 0}}
body.enlarge figure{{position:fixed;inset:0;display:grid;align-content:center;background:#171716;z-index:3}}
body.enlarge figure img{{max-height:100vh;min-height:0;cursor:zoom-out}}
@media(max-width:760px){{header img{{width:108px}}small,footer,p{{font-size:13px}}.modes label{{font-size:13px;gap:4px;padding:6px}}b{{font-size:16px}}.angles label{{padding:4px 8px;font-size:13px}}figure img{{min-height:0;max-height:none}}}}
{''.join(css)}
</style></head>
<body><main>
<header><img alt="Рябина" src="{uri(ROOT/'art/signs/brand.png')}"><small>Mega Retail Together · Примерка 07</small></header>
{fields}
<nav class="modes" aria-label="Интерфейс">{styles}</nav>
<nav class="angles" aria-label="Игровая ситуация">{views}</nav>
{''.join(body)}
<footer><span>1, 2, 3 — оформление &nbsp; · &nbsp; ← → — ракурс &nbsp; · &nbsp; Щелчок по кадру — увеличить</span><span>Godot 4.7.2 &nbsp; · &nbsp; 1600 × 900</span></footer>
</main><script>
const choices = name => [...document.querySelectorAll('input[name="'+name+'"]')];
document.addEventListener("keydown", event => {{
 if(event.ctrlKey||event.metaKey||event.altKey) return;
 if(["1","2","3"].includes(event.key)) choices("look")[Number(event.key)-1].checked=true;
 if(event.key==="Escape") document.body.classList.remove("enlarge");
 if(event.key==="ArrowLeft"||event.key==="ArrowRight") {{
   event.preventDefault();
   const all=choices("scene");
   const index=all.findIndex(el=>el.checked);
   all[(index+(event.key==="ArrowLeft"?-1:1)+all.length)%all.length].checked=true;
 }}
}});
document.querySelectorAll("figure").forEach(el=>el.onclick=()=>document.body.classList.toggle("enlarge"));
</script></body></html>"""

if __name__ == '__main__':
    Path(sys.argv[1]).write_text(build(), encoding='utf-8')
