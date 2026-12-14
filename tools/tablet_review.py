"""Bundle unmodified Godot screenshots into a self-contained, navigable review."""
import base64, json, sys
from pathlib import Path
src = Path(__file__).resolve().parents[1] / 'screenshots'
frames = [
 ("home","Рабочий стол","Нажмите на любой из восьми значков. Кнопка открытия магазина покажет рабочий стол во время смены."),
 ("browser","Браузер","В каталоге видно, сколько товара на полках и в запасе. Нажмите на корзину справа вверху."),
 ("cart","Корзина","Четыре коробки обойдутся в 152 ₽. После оформления заказа останется 848 ₽. Перейдите к разгрузке."),
 ("dock","Разгрузка","Склад у дальней стены магазина. Через «Порядок» можно найти конкретную коробку."),
 ("mail","Почта","До открытия газета принимает объявления на одну смену. Проверьте остаток и посчитайте, сколько надо продать дополнительно."),
 ("build","Развитие","Дополнительные стеллажи и лицензии на отделы покупают здесь. Касса остаётся свободной для покупателей."),
 ("prices","Цены","В одной строке видны закупочная цена, розничная и маржа. После снятия с полки цена у покупателя зафиксирована."),
 ("care","Уборка","Одна пачка лежит на полу, другую оставили у чужого ценника. Выберите первую строку или откройте «Выкладку»."),
 ("locator","Метка в зале","Метка указывает направление и расстояние. Когда вы поднимете потерянный товар, она исчезнет."),
 ("supply","Выкладка","Коробки на складе и в зале. Нажмите «Найти коробку» для примера подсказки у полки с хлопьями."),
 ("guide","У полки","Второй день. В руках коробка хлопьев. Метка нашла место между упаковками. Каждую пачку ставите сами."),
 ("open","Смена","Внизу видны непрочитанные письма и оставшиеся дела. Нажмите «Завершить день», чтобы посмотреть итог после ухода очереди."),
 ("checkout","Касса","На кассе товары сканируют по одному. Деньги поступают после оплаты."),
 ("bank","Банк","Здесь показано, как менялся остаток на счёте. В закупки входят все оплаченные сегодня коробки."),
 ("report","Отчёты","Промежуточный результат продаж. Маржа по товарам помогает решить, что стоит заказать к следующему открытию."),
 ("summary","Итоги дня","К закрытию обслужены последние покупатели. Прибыль учитывает себестоимость проданных товаров и рекламу. В остатке на счёте учтены также закупки и лицензия."),
 ("history","История","Наутро в банке можно открыть выписку за вчера. Стрелки переключают дни."),
 ("paper","Обои","Выберите один из трёх пейзажей для рабочего стола."),
 ("home1","Тёплый вечер","Иконки остаются на привычных местах. В игре обои сохраняются в настройках."),
 ("home2","Север","Эта тема холоднее по тону. Клик по значку «Обои» вернёт к выбору пейзажа.")
]
images = []
for key,title,desc in frames:
    path = (src if key in ['dock','checkout'] else src/'tablet')/(key+'.png')
    images.append([key,title,desc,"data:image/png;base64,"+base64.b64encode(path.read_bytes()).decode('ascii')])
html = '''<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Рябина · Планшет В</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#11201f;color:#f8f6ea;font:16px/1.45 system-ui,sans-serif}
main{width:min(95vw,1440px,calc((100vh - 182px)*1.778));min-width:min(95vw,760px);margin:0 auto;padding:14px 0}
header,footer,.row{display:flex;gap:12px;align-items:center;justify-content:space-between;flex-wrap:wrap}
b{font-size:23px;letter-spacing:-.7px}b i{margin-right:9px;color:#fa957c;font-style:normal}small{color:#abc8bf}
#stage{aspect-ratio:16/9;position:relative;margin:12px 0;overflow:hidden;border-radius:12px;background:#172d2a}
img{display:block;width:100%;height:auto}button,select{cursor:pointer;border:1px solid #55746d;border-radius:9px;background:#193530;color:#f8f6ea;padding:9px 14px;font:inherit}
button:hover,select:hover{background:#356158}button:focus-visible,select:focus-visible{outline:2px solid #ffd78b}
.hot{position:absolute;background:transparent;border:0;padding:0}.hot:hover,.hot:focus-visible{background:#fff3;outline:2px solid #ffe4a8}
h1{font-size:18px;margin:0}p{color:#d0dfdb;margin:4px 0 0;max-width:85ch}.note{font-size:13px;color:#a6c0b9;margin-top:12px}
@media(max-width:720px){body{font-size:14px}small{display:none}b{font-size:20px}button,select{padding:7px 10px}.row,footer,header{gap:7px}}
</style>
<main><header><b><i>Рябина</i>Планшет В</b><div class="row"><button id="home">Домой</button><select id="jump" aria-label="Кадр игры"></select></div></header>
<div id="stage"><img id="frame" alt=""></div>
<footer><h1 id="heading"></h1><div class="row"><button id="prev" aria-label="Назад">←</button><span id="num"></span><button id="next" aria-label="Далее">→</button></div></footer>
<p id="info" aria-live="polite"></p><div class="note">Примерка 08 · Галерея игровых кадров из Godot. Экраны сняты в разных контрольных точках. Стрелки листают кадры, Esc возвращает на стол. Покупки и выкладка работают в игре для Windows.</div></main>
<script>
const frames = __FRAMES__;
const $ = id=>document.getElementById(id);
let index=0, desk='home';
const apps=['browser','mail','bank','prices','care','build','report','paper'];
const pads=['home','open','home1','home2'];
for (const [k,title] of frames) $('jump').add(new Option(title,k));
function hot(dest,x,y,w,h){
 const b=document.createElement('button');b.className='hot';b.title=frames.find(f=>f[0]===dest)[1];
 b.setAttribute('aria-label',b.title);b.onclick=()=>show(dest);
 Object.assign(b.style,{left:(x/14.4)+'%',top:(y/8.1)+'%',width:(w/14.4)+'%',height:(h/8.1)+'%'});
 $('stage').append(b);
}
function show(k){
 index=frames.findIndex(f=>f[0]===k);
 const [key,title,desc,url]=frames[index]; $('jump').value=k;
 $('stage').querySelectorAll('button').forEach(b=>b.remove());
 $('heading').textContent=title;$('info').textContent=desc;$('frame').src=url;$('frame').alt=title;
 $('num').textContent=(index+1)+' / '+frames.length;
 if(pads.includes(k)){
   desk=k;
   apps.forEach((dest,i)=>hot(dest,180+i*136,546,128,139));
   hot(k==='open'?'summary':'open',1030,144,222,51);
 }else if(!['guide','locator','summary','checkout','dock'].includes(k)){
   hot(desk,640,700,160,43);hot(k==='cart'?'browser':desk,160,700,143,43);
 }
 if(k==='paper') ['home','home1','home2'].forEach((dest,i)=>hot(dest,182+364*i,275,348,288));
 if(k==='cart'){hot('browser',983,155,281,45);hot('dock',921,547,315,57)}
 if(k==='browser')hot('cart',983,155,281,45);
 if(k==='care'||k==='supply'){hot('care',886,162,176,45);hot('supply',1073,162,187,45)}
 if(k==='care')hot('locator',1017,345,222,47);
 if(k==='supply')for(let i=0;i<4;i++)hot('guide',1017,345+i*72,222,47);
 if(k==='summary')hot('history',394,620,651,63);
}
$('jump').onchange=e=>show(e.target.value);
$('home').onclick=()=>show(desk);
function change(n){show(frames[(index+n+frames.length)%frames.length][0])}
$('prev').onclick=()=>change(-1);$('next').onclick=()=>change(1);
window.onkeydown=e=>{if(e.key==='Escape')show(desk);if(e.target.tagName==='SELECT')return;if(e.key==='ArrowRight')change(1);if(e.key==='ArrowLeft')change(-1)};
show('home')
</script></html>'''
Path(sys.argv[1]).write_text(html.replace('__FRAMES__',json.dumps(images,ensure_ascii=False)),encoding='utf-8')
