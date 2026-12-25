# Preview sheets for approval. arg: folder with the renders
import sys, json, numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,'tools/isles')
from common import spin, TURN
S=sys.argv[1]; F=lambda n: ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', n); O='screenshots/islands/'
N=dict(oak='OAK ISLE',farm='THE FARM',trader='TRADER POST',mushroom='SPORE GARDEN',vending='SODA STOP',dead='DEADWOOD',ruin='THE GRAVEYARD',castle='THE CRYPT',skydock='THE SKYDOCK',wreck='THE WRECK')
def sheet(name, ids):
    W,H=900,558; s=Image.new('RGB',(W*2,H*len(ids)))
    for i,k in enumerate(ids):
        for j,x in enumerate((k,k+'_eye')): s.paste(Image.open(f'{S}/{x}.jpg').resize((W,H),Image.LANCZOS),(j*W,i*H))
        ImageDraw.Draw(s).text((18,i*H+12),N[k],font=F(34),fill='white',stroke_width=4,stroke_fill='black')
    s.save(f'{O}{name}.jpg',quality=92)
sheet('1-oak-farm-trader',['oak','farm','trader']); sheet('2-spore-soda-deadwood',['mushroom','vending','dead']); sheet('3-graveyard-crypt',['ruin','castle']); sheet('4-skydock-wreck',['skydock','wreck'])
m=Image.open(S+'/map.jpg'); w,h=m.size; m.crop((int(w*.17),int(h*.1),int(w*.84),int(h*.97))).save(O+'0-whole-map.jpg',quality=93)
now=json.load(open('assets/islands/now/cells.json')); P=json.load(open('tools/isles/positions.json')); q=9
col=dict(oak='#5fae3a',farm='#d8b04a',trader='#d3323a',mushroom='#2f9f98',vending='#e85a8c',dead='#7a5230',ruin='#8b9096',castle='#7a4fc0',skydock='#4a90d0',wreck='#d0702a')
im=Image.new('RGB',(1440,840),'#14202e'); d=ImageDraw.Draw(im)
for t,cx in (('NOW',400),('NEW',1110)):
    cy=370; d.text((cx-320,14),t,font=F(34),fill='white')
    for k in now:
        c=now[k]
        if t=='NEW':
            j=json.load(open(f'assets/islands/{k}.json')); loose={tuple(p) for r in j['rocks'].values() for p in r}
            c=[(P[k][0]+a,P[k][1]+b) for a,b in (spin(x,z,TURN.get(k,0)) for x,z in {(x,z) for n,x,y,z in j['blocks'] if y==0 and (x,z) not in loose}|{(x,z) for x,z,h in j['top']})]
        for x,z in c: d.rectangle((cx-x*q,cy+z*q,cx-x*q+q-1,cy+z*q+q-1),fill=col[k])
        a=np.array(c); d.text((cx-a[:,0].mean()*q,cy+a[:,1].mean()*q),N[k],font=F(14),fill='white',anchor='mm',stroke_width=3,stroke_fill='black')
    d.rectangle((cx-q,cy-q,cx+2*q,cy+2*q),fill='white'); d.text((cx+4,cy+34),'HOME',font=F(14),fill='white',anchor='mm')
im.save(O+'5-spacing-now-vs-new.jpg',quality=93)
