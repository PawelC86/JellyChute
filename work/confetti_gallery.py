from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import json, zipfile
root=Path(__file__).resolve().parents[1]
work=root/'work'
jellies=['Star','Mango','Bubbles','Pickle','Sir Pounce','Barkley','Toasty','2 Chainz','Buzzbert','Sir Sparkles','Wobblebot','Booberry','Chef Wobble','2 Chainz']
chutes=['Starfall','Sunny Side','Cloud Nine','Pickle Express','Emergency Underpants','Holy Cow!','Royal Flush','Flying Breakfast','Definitely Safe','Disco Drop','Bling Bling','Purrfect Landing','Woof Woof','Royal Flush']
font=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',21)
# Full-resolution screenshots, grouped without rescaling the game view.
for sheet,start in enumerate(range(0,14,4),1):
    indices=list(range(start,min(start+4,14)))
    rows=(len(indices)+1)//2
    board=Image.new('RGB',(1080,rows*1000),(255,241,208))
    d=ImageDraw.Draw(board)
    for cell,index in enumerate(indices):
        x,y=(cell%2)*540,(cell//2)*1000
        d.text((x+12,y+8),f'{index+1:02d}. {jellies[index]} + {chutes[index]}',font=font,fill=(64,19,51))
        with Image.open(work/f'confetti-podium-{index:02d}.png') as shot:
            board.paste(shot,(x,y+40))
    board.save(work/f'confetti-podium-gallery-{sheet}.png',optimize=True)
with zipfile.ZipFile(work/'confetti-podium-screenshots.zip','w',zipfile.ZIP_DEFLATED) as bundle:
    for i in range(14):
        bundle.write(work/f'confetti-podium-{i:02d}.png',f'{i+1:02d}-{jellies[i]}-{chutes[i]}.png')
print('Created four galleries and a ZIP of fourteen original screenshots')
