"""Pack paired Godot captures and the MP4 into a local, self-contained review."""
import base64
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
shots = ROOT / 'screenshots'
pages = (
    ('tilt', 'Наклон головы', 'Когда он смотрит на часы, особенно хорошо видна линия от затылка до воротника.'),
    ('nod', 'Повтор в замедлении', 'Два ракурса одного жеста. Слева примерка 05, справа 06. Скорость воспроизведения уменьшена вдвое.'),
    ('neutral', 'В покое', 'Воротник куртки опустили, чтобы он оставлял место под подбородком.'),
    ('collar', 'Ворот свитера', 'Шея плавно расширяется к плечам. У основания ворот свитера прилегает плотнее.'),
    ('nape', 'Со спины', 'При наклоне основание шеи остаётся на месте между плечами.'),
    ('turn', 'Поворот', 'Покупатель наклоняется к терминалу и переводит взгляд на карту.'),
    ('portrait', 'Портрет', 'Посадка головы и воротника при обычном освещении студии.'),
    ('neighbors', 'Вместе', 'Два постоянных покупателя «Рябины». Для сравнения сохранили их рост и позы из игры.'),
    ('face', 'Лицо', 'Короткая стрижка, седина у висков, лёгкая щетина.'),
    ('profile', 'Профиль', 'В профиль видны переход от затылка к шее и посадка воротника.'),
    ('full', 'В полный рост', 'В очереди покупатель переносит вес с ноги на ногу.'),
    ('gesture', 'Жест', 'Сначала поворачивает запястье, затем опускает взгляд.'),
    ('wrist', 'Часы', 'Циферблат повёрнут к владельцу. Стрелки идут по времени магазина.'),
    ('paying', 'Оплата', 'После последнего сканирования он подносит карту к считывателю.'),
    ('compare', 'У кассы', 'Съёмка в торговом зале при одинаковом свете. В каждой паре сначала показана предыдущая модель.'),
    ('motion', 'Движение', 'Шесть секунд ожидания и оплаты. В кадре та же модель, что и в магазине.'),
    ('shop', 'В магазине', 'На ленте молоко и хлопья. Пока кассир не начал сканировать покупки, есть время взглянуть на часы.'),
)

def uri(path, mime='image/png'):
    data = base64.b64encode(path.read_bytes()).decode('ascii')
    return 'data:' + mime + ';base64,' + data

def photo(path, caption):
    return f'<figure><img alt="{caption}" src="{uri(path)}"><figcaption>{caption}</figcaption></figure>'

def make_page(movie, comparison=None):
    items = [p for p in pages if comparison or p[0]!='nod']
    keys = [k for k,_,_ in items]
    controls = ''.join(f'<input type="radio" name="shot" id="{key}" aria-label="{label}" {"checked" if i==0 else ""}>' for i,(key,label,_) in enumerate(items))
    labels = ''.join(f'<label for="{key}">{label}</label>' for key,label,_ in items)
    active = ','.join(f'#{key}:checked~nav [for={key}]' for key in keys)
    focus = ','.join(f'#{key}:focus-visible~nav [for={key}]' for key in keys)
    visible = ','.join(f'#{key}:checked~.show-{key}' for key in keys)
    blocks = []
    for key,label,description in items:
        if key=='neighbors':
            content = photo(shots/'neighbors.png','Постоянные покупатели') + photo(shots/'together.png','В полный рост')
        elif key=='compare':
            content = ''.join(
                photo(shots/'before'/(name+'.png'),'05 · '+title) + photo(shots/(name+'.png'),'06 · '+title)
                for name,title in [('waiting','В очереди'),('hurry','Часы'),('quickpay','Карта')])
        elif key=='shop':
            content = photo(shots/'cashier.png','С места кассира') + photo(shots/'hurry.png','В очереди') + photo(shots/'dial.png','Циферблат') + photo(shots/'quickpay.png','У терминала')
        elif key in ('nod','motion'):
            clip = comparison if key=='nod' else movie
            content = f'<video class="{"paired" if key=="nod" else "solo"}" playsinline controls muted loop preload="metadata" src="{uri(clip,"video/mp4")}"></video>'
        else:
            content = photo(shots/'before'/(key+'.png'),'05 · Было') + photo(shots/'after'/(key+'.png'),'06 · Стало')
        blocks.append(f'<section class="show-{key}" aria-label="{label}">{content}<p>{description}</p></section>')
    return f"""<!doctype html>
<html lang="ru"><head><meta charset="utf-8"><title>Рябина · Покупатель с часами</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
*{{box-sizing:border-box}} body{{margin:0;color:#282d2c;background:#f8f6f0;font:16px/1.45 system-ui,sans-serif}}
main{{margin:auto;max-width:1280px;padding:24px clamp(14px,4vw,48px)}} header,nav{{display:flex;align-items:center}}
header{{border-bottom:1px solid #d5cfc4;padding-bottom:14px;justify-content:space-between;color:#692334}}
b{{font:italic bold 29px Georgia,serif}} small{{font-size:13px;letter-spacing:.03em}}
h1{{font:normal clamp(27px,4vw,46px)/1.08 Georgia,serif;margin:26px 0 16px;letter-spacing:-.03em}}
nav{{gap:4px;flex-wrap:wrap;margin:0 0 16px}}label{{padding:8px 13px;border-radius:4px;cursor:pointer;font-size:15px}}
label:hover{{background:#eee7dd}}input{{position:absolute;width:1px;height:1px;opacity:0}}
section{{display:none;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}}
{active}{{color:#fff9ef;background:#78263b}} {focus}{{outline:3px solid #987049;outline-offset:2px}}
{visible}{{display:grid}}
figure{{margin:0;position:relative;background:#d9d4c6;border-radius:6px;overflow:hidden}}
figcaption{{position:absolute;bottom:12px;left:12px;padding:4px 10px;background:#fffcf2ed;border-radius:3px;font-size:14px}}
img,video{{display:block;width:100%;height:auto}}video{{grid-column:1/-1;max-width:min(71vh,820px);margin:auto;border-radius:6px}}
video.paired{{max-width:min(131vh,1184px)}}
p{{grid-column:1/-1;margin:0;color:#4f524d}}footer{{margin-top:24px;border-top:1px solid #d5cfc4;padding:12px 0;color:#686761;font-size:13px}}
.show-shop,.show-neighbors{{grid-template-columns:1fr}}.show-shop figure,.show-neighbors figure{{max-width:950px;margin:auto}}
@media(min-width:900px){{section:not(.show-shop,.show-neighbors) figure{{max-width:69vh;justify-self:end}}section:not(.show-shop,.show-neighbors) figure:nth-child(even){{justify-self:start}}p{{text-align:center}}}}
@media(max-width:620px){{main{{padding-top:12px}}section{{grid-template-columns:1fr;gap:8px}}label{{font-size:14px;padding:7px 10px}}figcaption{{font-size:12px}}}}
</style></head>
<body><main><header><b>Рябина</b><small>Mega Retail Together · 06</small></header>
<h1>Покупатель с часами. Посадка головы</h1>{controls}<nav aria-label="Ракурс">{labels}</nav>
{''.join(blocks)}
<footer>Godot 4.7.2 · Портреты сняты с одинаковых ракурсов при одном освещении. На вкладке «Вместе» можно сравнить рост покупателей, на вкладке «У кассы» — увидеть, что изменилось в игре.</footer>
</main></body></html>"""

if __name__ == '__main__':
    Path(sys.argv[2]).write_text(make_page(Path(sys.argv[1]),Path(sys.argv[3]) if len(sys.argv)>3 else None), encoding='utf-8')
