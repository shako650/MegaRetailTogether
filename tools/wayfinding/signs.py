from pathlib import Path
import subprocess
out=Path(__file__).resolve().parent
textures=out.parents[1] / 'art/signs'
def make(id,w,h,body):
    f=out/(id+'.svg')
    f.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'+body+'</svg>')
    subprocess.run(['inkscape',str(f),'--export-filename='+str(textures/(id+'.png'))],check=True)
wine='#752832'
cream='#fff0ce'
green='#25463b'
gold='#deb170'
def fruit(x,y):
    return f'<circle cx="{x}" cy="{y}" r="16" fill="#ffb28e"/><circle cx="{x-5}" cy="{y-6}" r="3" fill="#ffe2b7"/>'
sprig='<path d="M167 35Q138 96 87 121M124 92L133 132M102 97L70 89M133 132L164 148M133 132L113 170" fill="none" stroke="#f4d197" stroke-width="5"/>'
for x,y,a in [(157,52,180),(149,68,8),(135,75,180),(132,90,32)]:
    sprig+=f'<path transform="translate({x} {y}) rotate({a})" d="M0 0Q28 -26 58 -3Q37 10 0 0" fill="#d2cd95"/>'
sprig+=''.join(fruit(x,y) for x,y in [(64,112),(99,122),(133,131),(164,147),(75,146),(109,157),(137,180),(66,180)])
make('brand',913,226,f'''<rect x="0" y="0" rx="0" width="913" height="226" fill="{wine}" stroke="#461924" stroke-width="6"/><rect x="13" y="13" rx="24" width="887" height="200" fill="none" stroke="#ce9069" stroke-width="3"/>{sprig}<text x="539" y="163" text-anchor="middle" fill="{cream}" font-size="155" font-family="DejaVu Serif Condensed" font-style="italic" font-weight="bold" letter-spacing="-6">Рябина</text>''')
def icon(i,col,accent):
    if i==0:
        body=f'<path d="M48 154Q83 90 106 21 M96 143Q100 88 135 40" fill="none" stroke="{col}" stroke-width="6"/>'
        for j in range(4):
            for d in [-1,1]:
                body+=f'<path transform="translate({67+j*11} {121-j*24}) rotate({24+56*d})" d="M0 0Q-16 -23 0 -41Q16 -18 0 0" fill="{col}"/>'
        for j in range(3):
            body+=f'<path transform="translate({98+j*7} {139-j*23}) rotate(62)" d="M0 0Q-16 -23 0 -41Q16 -18 0 0" fill="{accent}"/>'
        return body
    if i==1:
        return f'''<path d="M53 51V30H80V51Q79 67 95 78V154H38V78Q53 67 53 51Z" fill="{col}"/><path d="M52 24H81M110 100H151L145 155H116Z" fill="none" stroke="{col}" stroke-width="7" stroke-linecap="round"/><path d="M46 96H87V130H46Z" fill="{accent}"/><path d="M119 118H141L138 146H122Z" fill="{col}"/><path d="M130 112L142 66L163 54" stroke="{col}" stroke-width="6" fill="none"/>'''
    return f'<path d="M38 118L55 65H125L144 118M105 67V37H140V54H105" fill="none" stroke="{col}" stroke-width="8"/><rect x="27" y="114" width="128" height="37" rx="6" fill="{col}"/><path d="M63 81H118M60 99H122" fill="none" stroke="{col}" stroke-width="7"/>'

# In the lower half of the atlas only the lettering is reversed. The back
# shares the front's physical outline, with the illustrated medallion on the right.
for i,txt in enumerate(['Бакалея','Напитки','Касса']):
    line='M149 25H660Q678 25 682 42Q686 63 712 65V139Q686 139 682 158Q678 177 660 177H149A90 90 0 1 1 149 25Z'
    art=f'<rect width="728" height="204" fill="{wine}"/><path d="{line}" fill="{cream}" stroke="{wine}" stroke-width="5"/><path d="M197 57V147" stroke="#b48546" stroke-width="3"/><g transform="translate(15 14) scale(.93)">{icon(i,green,"#c28b4d")}</g>'
    text=f'<text text-anchor="middle" x="435" y="132" font-family="DejaVu Serif Condensed" font-weight="bold" font-size="90" fill="{wine}" letter-spacing="-2">{txt}</text>'
    make('enamel'+str(i),728,408,art+text+f'<g transform="translate(0 204)">{art}<g transform="translate(870 0) scale(-1 1)">{text}</g></g>')
for id,txt in [('stockroom','Склад'),('exit','Выход')]:
    make(id,520,148,f'<rect width="520" height="148" fill="{green}"/><rect x="10" y="10" width="500" height="128" rx="14" fill="none" stroke="#c6a066" stroke-width="3"/><text text-anchor="middle" x="260" y="101" font-family="DejaVu Serif Condensed" font-weight="bold" font-size="82" fill="{cream}">{txt}</text>')
