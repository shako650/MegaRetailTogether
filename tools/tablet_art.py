"""Original vector artwork for the shop tablet. Run with Python 3."""
import random, math
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'art/tablet'
out.mkdir(parents=True,exist_ok=True)
def write(name,w,h,body,scale=1):
    (out/(name+'.svg')).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w*scale}" height="{h*scale}" viewBox="0 0 {w} {h}">{body}</svg>\n')
def path(d,c):return f'<path fill="#{c}" d="{d}"/>'
def line(d,c,w):return f'<path fill="none" stroke="#{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" d="{d}"/>'
def circle(x,y,r,c):return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#{c}"/>'
def gradient(n,a,b):return f'<linearGradient id="{n}" x2="0" y2="1"><stop stop-color="#{a}"/><stop offset="1" stop-color="#{b}"/></linearGradient>'
def pine(x,y,h,c):
    return f'<g transform="translate({x} {y}) scale({h/100:.3f})">'+path('M-2 0L-2 -12 -20 -10 -12 -22 -18 -21 -7 -41 -15 -36 -7 -54 -11 -52 -4 -69 -7 -65 0 -102 8 -64 5 -67 13 -48 7 -51 16 -34 9 -38 21 -18 13 -22 22 -11 2 -13 2 0Z',c)+'</g>'
def house(x,y,w,c,r):
    return f'<g transform="translate({x} {y}) scale({w/40:.3f})">'+path('M0 0V-16L10 -29 20 -16V0Z',c)+path('M20 0V-16H40V0Z','d39a67')+path('M-2 -14L10 -30H33L43 -14H19L10 -26Z M27 -30V-36H31V-30Z',r)+path('M6 -11H12V-5H6ZM24 -11H29V-5H24ZM33 -11H38V-5H33Z','325154')+'</g>'
def landscape(id,colors):
    rng=random.Random(23)
    sky,haze,sun,far,mid,lake,a,b,c,d,grass,fruit=colors.split()
    s='<defs>'+gradient('sky',sky,haze)+gradient('lake',lake,a)+gradient('land',c,d)+'</defs>'
    s+=path('M0 0H1152V400H0Z','url(#sky)'.replace('url(#sky)','SKY')).replace('#SKY','url(#sky)')
    s+=circle(721,203,62,sun)
    s+='<g opacity=".55">'+path('M254 171Q296 157 344 160Q380 134 440 150Q489 137 516 161L605 170Z M745 126Q768 111 810 118Q845 88 916 110L971 126Z M100 232Q155 204 222 226L357 232Z M639 209Q701 198 757 206Q774 193 836 205L862 209Z',haze)+'</g>'
    for x,y,z in [(497,122,1),(538,105,.69),(560,135,.57)]:
        s+=f'<g transform="translate({x} {y}) scale({z})">'+line('M0 0Q-5 -7 -14 -7Q-6 -9 0 -3Q7 -11 16 -9Q6 -8 0 0',b,1.6)+'</g>'
    s+=path('M0 245L114 228 198 247 277 231 345 239 420 203 462 216 490 207 545 229 578 225 641 257 686 247 774 258 847 229 913 239 1040 211 1152 249V361H0Z',far)
    s+=path('M0 284Q95 244 206 272T360 281Q405 271 457 260T585 269L689 291Q751 272 824 278Q906 252 978 273Q1110 265 1152 219V364H0Z',mid)
    s+=path('M0 277Q90 254 166 293Q266 283 398 327L537 337L731 326Q793 314 818 308Q914 282 994 293L1152 254V400H0Z',a)
    s+='<path d="M0 332H1152V570H0Z" fill="url(#lake)"/>'
    for i in range(66):
        y=rng.randint(333,471)
        x=int(rng.gauss(717,52+(y-332)/3))
        s+=f'<path opacity=".6" stroke="#{sun}" stroke-width="{rng.choice([1,2,3])}" d="M{x} {y}h{rng.randint(6,63)}"/>'
    s+=path('M0 313Q167 265 411 337L561 356L469 363 107 358 0 390Z M1152 251Q1058 256 966 296L769 343L1152 352Z',b)
    for i in range(57):
        x=rng.randint(130,467)
        s+=pine(x,int(309+(x-130)*.14),rng.randint(8,36),b)
    for i in range(43):
        x=rng.randint(825,1152)
        s+=pine(x,int(338-(x-825)*.215),rng.randint(15,57),b)
    s+=path('M0 376Q190 296 340 333T623 391Q426 405 342 397L0 451Z',grass)
    for x,y,w in [(302,348,49),(398,364,31),(430,365,45),(500,379,24),(365,379,57)]:
        s+=house(x,y,w,sun,fruit)
    for x in range(30,268,12):
        s+=pine(x,rng.randint(348,380),rng.randint(28,85),b)
    s+=path('M0 316Q107 323 230 379Q376 416 573 438L488 445 240 453 0 534Z M1152 290Q1002 357 914 372L807 395 1152 422Z',b)
    s+=path('M0 350Q113 379 194 418T452 476L673 512Q758 471 884 436L953 407 1152 362V688H0Z',c)
    for i in range(110):
        x=rng.randint(752,1152)
        s+=pine(x,int(513-(x-752)*.35),int((x-701)*rng.uniform(.06,.41)),c)
    for i in range(25):
        x=rng.randint(5,234)
        s+=pine(x,int(432+x*.32),int(rng.uniform(.39,1)*(270-x*.61)),c)
    s+='<path d="M0 414Q183 426 322 494Q424 522 553 517Q782 509 975 437L1152 392V700H0Z" fill="url(#land)"/>'
    # Rowan bough hanging in front of the lake, individually drawn leaflets.
    s+=line('M1160 132Q1082 239 933 233Q894 239 881 264 M1054 216Q954 221 865 180',d,7)
    for x,y,angle,z in [(931,233,193,.87),(1007,222,142,1),(1096,190,115,1.14),(946,212,228,.77),(871,183,191,.71)]:
        s+=f'<g transform="translate({x} {y}) rotate({angle}) scale({z})">'+line('M0 0Q60 -5 144 1',d,2.4)
        for t in (15,40,65,90):
            for side in (-1,1):
                s+=f'<g transform="translate({t} -1) scale(1 {side})">'+path('M0 0Q8 27 47 35Q36 9 0 0',c if t%2 else d)+'</g>'
        s+=path('M105 0Q133 17 166 1Q134 -14 105 0',c)+'</g>'
    for x,y,z in [(878,270,1),(1055,285,1.35)]:
        s+=f'<g transform="translate({x} {y}) scale({z})">'+line('M10 -57L0 -16L-20 1M-1 -18L14 -2 M0 -11V8',d,2.8)
        for u,v in [(0,0),(-22,2),(22,7),(-14,17),(5,18),(0,32)]:
            s+=circle(u,v,10,fruit)+circle(u-3,v-4,2.4,'ffbd83')
        s+='</g>'
    write('land'+str(id),1152,688,s)
for j,p in enumerate([
    '9ecccf ffe6b0 fff6dc e8c49c bac0a0 f5d8a2 76a89b 487e72 204e4a 0e2b30 d7b266 c45135',
    'd9a1a1 ffcb8e fff1b9 e4977a c58174 f9bc84 b47c75 7a5768 492f49 271e32 e5a558 b44432',
    '96afca f6dfce fff8eb b5b4c6 979eb9 e4d5d9 8197b3 526888 293d60 17233f aebcc8 b9474b']):
    landscape(j,p)
# App symbols, 72 px grid, two-tone enamel with an upper edge highlight.
def icon(name,light,dark,art):
    write(name,72,72,'<defs>'+gradient('paint',light,dark)+'</defs><rect width="72" height="72" rx="17" fill="url(#paint)"/><rect x="1" y="1" width="70" height="70" rx="16" stroke="#ffffff" opacity=".25" fill="none"/>'+art,2)
w='fff9ed'
icon('web','4badd5','21589a',circle(36,36,23,'ebfaed')+circle(36,36,20,'3686b2')+line('M17 29H55M17 43H55M36 16C22 23 22 49 36 56C50 49 50 23 36 16Z',w,2.5)+path('M49 22L39 39 22 49 33 32Z','fbc364')+path('M39 39L22 49 33 32Z',w))
icon('mail','ed9755','b84330','<rect x="12" y="20" width="48" height="33" rx="5" fill="#ffefdb"/>'+path('M12 25L36 42 60 25V49L44 36 36 43 28 36 12 49Z','e9c292')+line('M13 24L33 38Q36 40 39 38L59 24','ce6142',3))
icon('bank','5baf91','226151',path('M12 28L36 14L60 28V31H12Z M13 52H59V57H13Z M18 34H23V49H18Z M28 34H33V49H28Z M39 34H44V49H39Z M49 34H54V49H49Z',w)+circle(36,24,3,'358066'))
icon('price','f3bf51','ce7e24',path('M14 18Q14 15 18 15H36L59 38 37 59 14 36Z',w)+circle(24,25,4,'d58330')+line('M35 32L43 40M30 37L38 45','b26b2b',3))
icon('care','4d9d9c','215b68',path('M17 25H32V39H17ZM35 19H54V39H35ZM14 42H58V46H14ZM17 48H21V55H17ZM51 48H55V55H51Z',w)+path('M22 25H27V31H22ZM42 19H47V27H42Z','f4b65d')+line('M10 19H24M17 12V26','ffe594',3))
icon('build','bd6866','853244',path('M16 33H56V55H16Z','ffe3b4')+path('M22 37H34V55H22ZM39 37H51V48H39Z','743246')+path('M16 17H56L62 28Q57 39 49 30Q42 40 36 30Q28 40 23 30Q16 39 10 28Z',w)+path('M25 17H32L30 28Q26 37 22 29Z M40 17H47L50 29Q44 37 41 28Z','e8916f'))
icon('reports','8b92bf','525481',path('M15 42H25V55H15ZM31 32H41V55H31ZM47 20H57V55H47Z',w)+line('M16 33L27 22 32 25 42 14','ffcf76',3.3))
icon('paper','bce7e7','4d9ab4',circle(47,24,9,'ffe5a0')+path('M0 49L22 23 45 45 56 34 72 45V54Q72 72 54 72H18Q0 72 0 54Z','477782')+path('M12 35L22 23 34 37 24 33 20 38Z',w)+path('M0 43Q41 67 72 42V54Q72 72 54 72H18Q0 72 0 54Z','22505e'))
