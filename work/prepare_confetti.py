"""Prepare generated confetti art as compact 64px transparent runtime sprites."""
from pathlib import Path
from PIL import Image, ImageOps, ImageDraw
import json, shutil
ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets/toon/confetti'
SOURCE = ROOT / 'work/source-art/confetti'
DEST.mkdir(parents=True, exist_ok=True)
SOURCE.mkdir(parents=True, exist_ok=True)
manifest = json.loads((DEST / 'generation-prompts.json').read_text(encoding='utf-8'))
report = []
for entry in manifest['assets']:
    asset = entry['id']
    archive = SOURCE / (asset + '.png')
    if not archive.exists():
        shutil.copy2(entry['source_path'], archive)
    with Image.open(archive) as src:
        src = src.convert('RGBA')
        alpha = src.getchannel('A')
        assert alpha.getextrema()[0] == 0, f'{asset}: missing transparency'
        bbox = alpha.point(lambda a: 255 if a >= 24 else 0).getbbox()
        assert bbox, asset
        image = src.crop(bbox)
        image.thumbnail((60,60), Image.Resampling.LANCZOS)
        sprite = Image.new('RGBA',(64,64))
        sprite.alpha_composite(image,((64-image.width)//2,(64-image.height)//2))
        out = DEST / (asset + '.png')
        sprite.save(out,optimize=True,compress_level=9)
        report.append({'id':asset,'size':[64,64],'bytes':out.stat().st_size})
(DEST / 'sizes.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
# Inspect every motif together at native runtime resolution and enlarged for QA.
board = Image.new('RGB',(7*150,4*170),(243,231,208))
draw = ImageDraw.Draw(board)
for i,item in enumerate(report):
    x,y=(i%7)*150,(i//7)*170
    with Image.open(DEST/(item['id']+'.png')) as sprite:
        preview=sprite.resize((96,96),Image.Resampling.NEAREST)
        board.paste(preview,(x+27,y+10),preview)
    draw.text((x+5,y+117),item['id'],fill=(64,19,51))
board.save(ROOT/'work/confetti-assets-review.png')
print(f'{len(report)} transparent sprites, 64x64px, {sum(r["bytes"] for r in report)} bytes total')
