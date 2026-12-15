"""Rebuild the original packaging atlas with Python 3 and Inkscape 1.2+."""
import subprocess, random, math
from pathlib import Path
art = Path(__file__).resolve().parents[1] / "art"
rows = """FIELDAY|ХЛОПЬЯ|КУКУРУЗНЫЕ|375 г|e8ae42|a03324|fff8df
SENMA|РИС|ЖАСМИН|800 г|124f48|f2ca89|fff6df
DORINI|Фузилли|PASTA • № 36|450 г|1a3456|b33e2d|fff4d8
ROCCA|ФАСОЛЬ|КРАСНАЯ|400 г|812a27|ecbc6f|fff5d5
УЛЕЙ №7|МЁД|ЛИПОВЫЙ|340 г|efbe5a|563416|fff5ce
MORIO|Какао|100% КАКАО|200 г|49241f|dfa684|fff3dc
Swerve|COLA|ORIGINAL|500 мл|9a1829|fff4dc|ffe6c3
limón|ЛАЙМ|И МЯТА|330 мл|306642|e3df75|fff7cc
Solaro|СОК|АПЕЛЬСИН|1 л|ed7623|244931|fff8da
АЛЬТА|ВОДА|РОДНИКОВАЯ|600 мл|346889|cbe8ee|ffffff
Луговая|МОЛОКО|ПИТЬЕВОЕ|3,2 %|f8f2de|22466b|977138
СЕВЕР|МОРС|КЛЮКВА|330 мл|65243e|f4cca6|fff2dd
LUNOR|COLOR|ГЕЛЬ ДЛЯ СТИРКИ|1,5 л|243d7a|ee985b|ffffff
VITRO|GLASS|ДЛЯ СТЁКОЛ|500 мл|c6e7e8|154763|246ea4
Irisée|Мыло|ЦВЕТОК ИРИСА|300 мл|f4dbca|76344b|ad4566
VELO|SOFT|ЛАВАНДА|1 л|665888|f7d8d9|ffffff
FENN|ПЕНА|ДЛЯ КУХНИ|450 мл|2b7774|fff1ba|f0f8e9
Nordell|WHITE|ПОРОШОК|900 г|f8f6ea|123974|367faf
KERA|ЧАШКА|КЕРАМИКА|350 мл|2f6664|fae2ad|ffffff
FORMA|КАШПО|ТЕРРАКОТА|12 см|be6347|fff5db|ffdfa0
Luume|СВЕЧА|КЕДР И ИНЖИР|180 г|eaddbd|443429|805d42
LINNE|ХЛОПОК|ПОЛОТЕНЦА|3 шт.|476677|eedbb8|ffffff
CANTO|МИСКА|ФАРФОР|18 см|f1cb85|903833|693d2a
RANGE|THERMO|ТЕРМОС|500 мл|303e44|ebb655|ffffff
BOLT|SPORT|МЯЧ|6+|ac422a|ffefa9|ffffff
MEKO|R-04|РОБОТ|5+|246096|fec641|ffffff
Лесок|Миша|МЯГКАЯ ИГРУШКА|3+|e0ad77|523025|653720
ТЁПА|КРЯ!|УТЁНОК|1+|f7bc4c|1a4554|963d1b
VROOM|GT 7|АВТОМОБИЛЬ|4+|972631|fff3c9|ffffff
KUBI|ЦВЕТА|ПИРАМИДКА|2+|245956|ffd987|ffffff
САДЫ|ГРУША|ХОЛОДНЫЙ ЧАЙ|500 мл|305349|f4d276|fff6df
ТАЛАЯ|ГРЕЙПФРУТ|ГАЗИРОВАННЫЙ|330 мл|9a3946|ffd5bc|ffeed8
NORD|ЛАТТЕ|КОФЕ СО ЛЬДОМ|330 мл|643829|cce3e5|ffeed2
Колос|БАТОН|НАРЕЗНОЙ|350 г|d99b48|843f24|fff6df
Зерно|РЖАНОЙ|НА ЗАКВАСКЕ|450 г|864327|ebc782|fff0cc
Колос|БУЛОЧКА|С МАКОМ|90 г|b8793b|4c2b21|fff6df
Тёплый дом|СЛОЙКА|С ЯБЛОКОМ|120 г|de9e50|476234|fff5de
Колос|БУБЛИК|С КУНЖУТОМ|100 г|c68642|572e24|fff2d6
Тёплый дом|КРУАССАН|СЛИВОЧНЫЙ|95 г|df9c50|76382a|fff6e2
Роща|ЯБЛОКИ|ОСЕННИЕ|500 г|b93c32|225841|fff4d3
Роща|ГРУШИ|КОНФЕРЕНЦИЯ|500 г|b0b746|474b23|fff6db
Южный сад|МАНДАРИНЫ|СЛАДКИЕ|500 г|eb8830|78331e|fff2d3
Грядка|ТОМАТЫ|СЛИВОВИДНЫЕ|400 г|d5432a|275743|fff3cf
Грядка|ОГУРЦЫ|КОРОТКИЕ|450 г|528141|163e33|f5efd8
Грядка|МОРКОВЬ|МЫТАЯ|500 г|e57828|673820|fff5cf
Луговая|КЕФИР|КЛАССИЧЕСКИЙ|2,5 %|ebe4d7|27674a|fff6da
Луговая|ЙОГУРТ|С ВИШНЕЙ|160 г|eee0ce|8f3543|ffeedd
Хуторок|СМЕТАНА|ГУСТАЯ|20 %|f6f0dc|2d5778|fff1df
Хуторок|МАСЛО|СЛИВОЧНОЕ|180 г|e4c078|775825|fff6d8
Сырная лавка|СЫР|СЛИВОЧНЫЙ|200 г|ebb34d|934727|fff0be
Луговая|ТВОРОГ|РАССЫПЧАТЫЙ|5 %|eee9d9|436693|fffbef
Ужин|ПЕЛЬМЕНИ|ДОМАШНИЕ|700 г|852f37|f8dc94|fff4df
Иней|ГОРОШЕК|ЗЕЛЁНЫЙ|400 г|39694e|d1db68|fff7e2
Ужин|ФРИ|КАРТОФЕЛЬ|500 г|d29236|7d342c|fff9df
Forno|ПИЦЦА|МАРГАРИТА|330 г|2c6151|ffbd68|fff7de
Льдинка|ПЛОМБИР|ВАНИЛЬНЫЙ|150 г|b5d3d5|385a83|fff3cc
Иней|ВИШНЯ|БЕЗ КОСТОЧКИ|300 г|69283d|ecb9ad|fff5da
Nocturne|ШОКОЛАД|ГОРЬКИЙ|72 %|412324|d9b677|fdf2d8
Хруст|ЧИПСЫ|МОРСКАЯ СОЛЬ|120 г|265875|f6c362|ffefd4
Горсть|МИНДАЛЬ|ЖАРЕНЫЙ|100 г|645035|e8ce9b|fff3df
Овсянка|ПЕЧЕНЬЕ|ОВСЯНОЕ|270 г|b46734|f0d383|fff5de
Венские|ВАФЛИ|С КАКАО|180 г|843c33|ffdb84|fff5dc
Капли|МАРМЕЛАД|ЯГОДНЫЙ|140 г|813750|e7b6ac|fff6df
ПОЛЕ|ПШЕНИЦА|ЦЕЛЬНОЕ ЗЕРНО|800 г|994633|ffc664|fff3d4""".splitlines()
def text(x,y,s,size,col,serif=False,slant=0,space=0):
    family="DejaVu Serif" if serif else "DejaVu Sans"
    return f'<text x="{x}" y="{y}" text-anchor="middle" fill="#{col}" font-size="{size}" font-family="{family}" font-weight="bold" letter-spacing="{space}" transform="rotate({slant} {x} {y})">{s}</text>'
def circle(x,y,r,c):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#{c}"/>'
def path(d,c):
    return f'<path d="{d}" fill="#{c}"/>'
def ellipse(x,y,w,h,t,c):
    return f'<ellipse rx="{w}" ry="{h}" transform="translate({x} {y}) rotate({t})" fill="#{c}"/>'
def fruit(x,y,r,orange):
    a=circle(x,y,r,'fff3be')+circle(x,y,r-6,'e48321' if orange else '9eb947')+circle(x,y,r-12,'fff4bf')
    for j in range(10):
        a+=f'<path transform="translate({x} {y}) rotate({36*j}) scale({r/100})" d="M4 -9 L4 -79 Q21 -86 44 -67 L7 -6Z" fill="#{"ffac21" if orange else "a4c947"}"/>'
    return a
def art_for(i,b,c):
    a=''
    rand=random.Random(i)
    if i in (0,1,2,3,5):
        a+=ellipse(180,368,125,18,0,'492f27')+path('M42 281 Q72 397 201 377 Q300 369 318 281Z','f5ede0')
        a+=ellipse(180,284,138,39,0,'ffffff')+ellipse(180,285,123,31,0,'a06535')
        if i==5:
            a+=ellipse(180,285,116,29,0,'683424')
            for j in range(6):a+=ellipse(145+j*14,289-j*2,4,14,j*8,'e1ac79')
        else:
            for j in range(85 if i==1 else 40):
                x=rand.randint(-98,98);y=rand.randint(211,291)+abs(x)*.24
                t=rand.randint(-48,48)
                if i==2:
                    for k in range(-2,3):
                        a+=ellipse(x+180+6*k,y+k*t/9,6,13,t-22,'cb7022')+ellipse(x+181+6*k,y-2+k*t/9,5,11,t-22,'f7c559')
                else:
                    w,h=[(23,14),(12,4),(0,0),(19,12)][i]
                    a+=ellipse(x+180,y,w,h,t,['c57c25','ccb997','','541821'][i])+ellipse(x+179,y-3,w-2,h-1,t,['ffd76b','ffffdf','','a63137'][i])
        if i==0:
            for x,y in [(98,241),(210,206),(191,279)]:a+=circle(x,y,16,'383453')+circle(x-4,y-5,6,'867593')
    elif i in (7,8):
        a+=ellipse(236,236,36,87,42,'305739')+ellipse(120,250,27,82,-42,'729838')+fruit(158,291,92,i==8)+fruit(233,328,61,i==8)
    elif i==4:
        for x,y in [(125,260),(225,260),(175,341)]:
            a+=path(f'M{x-48} {y} l24 -41 h48 l24 41 -24 41 h-48Z','dd8622')
        a+=ellipse(179,284,38,53,-30,'fff3c4')+ellipse(187,287,28,44,-30,'4b321f')
        for y in [270,291,312]:a+=ellipse(187+(y-290)*.5,y,28,6,-30,'fcc22f')
    elif i==6:
        a+=path('M0 370 Q70 220 202 265 T360 201 V253 Q291 349 171 308 T0 383Z','fff4df')
        for x,y,r in [(65,255,15),(108,230,9),(276,354,19),(309,327,8)]: a+=circle(x,y,r,'f8bd94')+circle(x,y,r-3,'ab2530')
    elif i in (9,10):
        a+=path('M0 360 L102 225 L147 275 L211 190 L360 370Z',b)+path('M128 300 L211 190 L286 280 L227 248 L212 270 L195 238Z','ffffff')
        a+=path('M0 341 Q80 270 214 330 T360 300 V395 H0Z','4693aa' if i==9 else '669164')
        a+=path('M0 371 Q115 325 229 359 T360 352 V391 H0Z','89bcc2' if i==9 else '9ab060')
    elif i==11:
        for x,y in [(121,293),(181,347),(247,276),(193,258),(233,333),(135,359)]:
            a+=ellipse(x+19,y-46,15,47,45,'70935b')+circle(x,y,39,'731c30')+circle(x-4,y-6,32,'c53840')+circle(x-12,y-17,9,'fb9980')
    elif i in (12,13,16,17):
        for j in range(4):
            a+=f'<g transform="translate({j*26-30} {j*10-10})">'+path('M42 365 Q65 178 195 213 Q80 234 42 365Z',b if j%2 else c)+'</g>'
        for x,y,r in [(206,322,36),(268,283,20),(258,360,10)]:
            a+=circle(x,y,r,c)+circle(x+1,y+1,r-4,rows[i].split("|")[4])
        a+=path('M223 195 L232 235 L268 245 L232 251 L223 293 L215 251 L174 245 L214 236Z',b)
    elif i>=18:
        pictures=[
          'M90 224 H240 V244 H292 V322 H237 Q230 360 200 364 H133 Q90 364 90 300Z M240 264 V301 H272 V264Z',
          'M92 256 H268 L242 373 H118Z M177 247 Q82 246 100 191 Q167 190 177 247 Q184 163 252 185 Q242 246 177 247',
          'M117 256 H243 V369 H117Z M181 247 Q139 241 188 183 Q228 235 181 247',
          'M67 244 H284 V278 H67Z M81 287 H292 V318 H81Z M66 327 H270 V359 H66Z',
          'M57 281 Q75 364 180 369 Q287 364 303 281Z M57 258 Q180 207 303 258 Q183 295 57 258',
          'M138 233 H222 L236 269 V376 H124 V269Z M139 192 H221 V225 H139Z',
          'M49 334 L243 193 L188 281 H303 L91 384 L156 311Z',
          'M110 235 H174 V205 H186 V235 H250 V319 H110Z M101 332 H260 V376 H101Z M135 267 V291 H152 V267Z M204 267 V291 H221 V267Z',
          'M109 279 C52 196 152 184 154 240 H205 C214 179 305 198 250 279 Q278 362 182 376 Q83 364 109 279Z',
          'M51 275 Q141 329 184 268 C139 177 260 153 261 238 L302 250 L255 269 Q263 359 149 363 Q64 363 51 275Z',
          'M42 322 L46 272 L101 257 L134 212 H217 L258 264 L315 282 V322Z M134 235 L119 261 H224 L208 235Z',
          'M53 356 L84 311 H276 L307 356Z M90 300 L127 252 H232 L270 300Z M134 244 L178 185 L224 244Z']
        a+=path(pictures[i-18],b).replace('<path ','<path fill-rule="evenodd" ')
        if i==28:
            for x in [98,252]:a+=circle(x,320,33,'242833')+circle(x,320,17,'dddddd')
        if i in (26,27):
            for x in ([150,210] if i==26 else [230]):a+=circle(x,289 if i==26 else 231,9,'fff6d5')
    else:
        for j in range(12):
            a+=f'<g transform="rotate({j*30+i*17} 180 296)">'+ellipse(180,243,9+i%5*4,50,12+i%4*10,b if j%2 else c)+'</g>'
        a+=circle(180,296,29,'ffce72')
    return a

def market(i,brand,title,sub,qty,a,b,c):
    # Five families of packaging, all dimensions in the original 360x480 cell.
    paper='fff5df'
    j=i-33
    ink = b if j<18 or j==19 else a
    if j in (1,18,19,21,23,24,25,26,27,28,29): ink=a
    if j==20: ink=b
    if j==22: ink=b
    if j<12:
        ink = '623c2b' if j<6 else '265336'
        h=f'<rect width="360" height="480" fill="#{paper}"/><rect x="14" y="13" width="332" height="454" rx="8" fill="none" stroke="#{ink}" stroke-width="4"/>'
        if j<6:
            h+=ellipse(180,266,114,66, -17,a)
            for x in range(4):h+=ellipse(108+x*43,289-x*13,7,35,-11,'fbe2aa')
            if j==4:h+=circle(180,264,31,paper)
            for x in range(27):h+=ellipse(180+89*math.cos(x*3.1),267+41*math.sin(x*5.2),2,4,50,ink)
        else:
            for x in [125,220]:
                h+=ellipse(x,273,58,73,23,a)
                h+=ellipse(x+25,199,34,13,-30,'5f873c')
                h+=ellipse(x-31,260,6,23,23,'ffe3ab')
        h+=text(180,71,brand,min(34,370//len(brand)),ink,True)+text(180,150,title,min(50,350//len(title)),ink,True)
        h+=text(180,395,sub,22,ink,space=1)+text(180,441,qty,25,ink)
        return h
    if j<18 or j==22:
        h=f'<rect width="360" height="480" fill="#{paper}"/>'+path('M0 0H360V89Q180 140 0 89Z',ink)
        h+=path('M0 327Q110 276 360 313V480H0Z',ink)
        h+=text(180,69,brand,min(48,372//len(brand)),paper,True)
        h+=text(180,195,title,min(63,424//len(title)),ink,True)+text(180,245,sub,25,ink)
        if j==13:
            for x in (154,210):h+=circle(x,325,32,'b83e49')+path(f'M{x} 295l26 -38 4 2 -26 39Z','4b6b46')
        else:
            h+=path('M126 337V296L178 260 231 296V337H194V315H169V337Z',paper)
            h+=path('M110 304L178 253 247 304 239 308 178 265 118 308Z',ink)
        return h+text(180,433,qty,52,paper,True)
    h=text(180,69,brand,min(54,412//len(brand)),c,True, -4)
    h+=text(180,148,title,min(53,418//len(title)),c)
    h+=ellipse(180,277,125,94,-8,paper)
    if j==21:
        h+=circle(180,277,86,'cc833f')+circle(180,277,77,'f2c466')
        for k in range(7):
            x,y=180+55*math.cos(k*0.9),277+55*math.sin(k*0.9)
            h+=circle(x,y,15,'bf4331')+ellipse(x-10,y-12,7,17,45,'568149')
    elif j in (18,19,23,25,26,27,29):
        col={18:'dbb679',19:'65a04c',23:'982441',25:'f7be48',26:'9c542b',27:'b47a3f',29:'de5a52'}[j]
        for k in range(12):
            x,y=180+74*math.cos(k*2.7),280+54*math.sin(k*1.1)
            h+=ellipse(x,y,20 if j!=26 else 13,19 if j in (19,23,29) else 30,k*25,col)+ellipse(x-6,y-8,3,7,k*25,'ffd7a4')
    elif j==20:
        for k in range(9):h+=ellipse(101+k*19,280,10,68,k*5-24,'eead3d')
    else:
        for y in range(3):
            for x in range(4):
                h+=f'<rect x="{95+x*44}" y="{217+y*42}" width="41" height="38" rx="6" fill="#774635"/>'
                h+=f'<rect x="{99+x*44}" y="{220+y*42}" width="32" height="28" rx="5" fill="#51271f"/>'
    return h+text(180,414,sub,24,c,space=1)+text(180,454,qty,25,c)

out='<svg xmlns="http://www.w3.org/2000/svg" width="3240" height="3840">'
for i,line in enumerate(rows):
    brand,title,sub,qty,a,b,c=line.split('|')
    out+=f'<svg x="{i%9*360}" y="{i//9*480}" width="360" height="480" overflow="hidden"><rect width="360" height="480" fill="#{a}"/>'
    if i==63:
        out+=path("M0 0 H360 V85 Q180 123 0 85Z",b)+text(180,71,brand,59,a,True,space=6)
        out+=text(180,163,title,49,c)
        for x,t in [(115,-21),(245,21),(180,0)]:
            out+=f'<g transform="translate({x} 274) rotate({t})">'
            out+=path("M-3 -33 H3 V96 H-3Z",b)+ellipse(0,-69,9,23,0,b)
            for y in range(-46,64,23):
                for sign in (-1,1):
                    out+=ellipse(15*sign,y,9,21,sign*42,c if y<0 else b)
            out+='</g>'
        out+=text(180,416,sub,26,c,space=1)+text(180,457,qty,25,b)+'</svg>'
        continue
    if i>=33:
        out+=market(i,brand,title,sub,qty,a,b,c)+'</svg>'
        continue
    if i%4==0:out+=path('M0 0 H360 V79 Q180 129 0 79Z',b)
    if i%4==1:out+=f'<rect x="14" y="12" width="332" height="456" rx="22" stroke="#{b}" stroke-width="4" fill="none"/>'
    if i%4==2:out+=path('M16 20 L344 9 L335 80 L25 95Z',b)
    if i%4==3:out+=f'<path d="M33 87H327 M33 97H327" stroke="#{b}" stroke-width="3"/>'
    out+=text(180,71,brand,min(64,426//len(brand)), ('ffffff' if i in [0,2,4,8,10,20,22] else a) if i%2==0 else b,i%3!=0,-3 if i%4==2 else 0)
    out+=text(180,159,title,min(58,417//len(title)),c,i in [2,5,6,14,26],-6 if i in [2,5,6,14,26] else 0)
    if i==30:
        out+=path('M183 204Q210 196 218 250C222 282 269 291 254 339C235 387 128 391 108 338C92 285 139 284 144 241Q152 205 183 204','eeca63')+ellipse(203,199,32,12,-32,'97b574')+path('M175 220L158 182L167 179L183 219Z','805328')
    elif i==31:
        out+=fruit(166,284,94,True).replace('ffac21','fa867c')+ellipse(260,244,20,47,44,'87aa64')
    elif i==32:
        out+=ellipse(180,282,117,86,0,'eee2cf')+circle(180,278,83,'fff6ec')+circle(180,278,69,'c7854a')+path('M180 323 Q82 240 153 240 Q173 240 180 266 Q204 218 225 250 Q245 272 180 323','fff1df')
    else: out+=art_for(i,b,c)
    out+=text(180,423,sub,min(29,382//len(sub)),c,space=1)+text(180,458,qty,25,b)
    out+='</svg>'
out+='</svg>'
source=Path(__file__).with_name('labels.svg')
source.write_text(out)
subprocess.run(['inkscape',str(source),'--export-filename='+str(art/'labels.png')],check=True)
