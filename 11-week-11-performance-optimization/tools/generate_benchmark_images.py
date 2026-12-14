from PIL import Image, ImageDraw
import os, random
random.seed(7)
out = 'tools/benchmark_images/feed'
os.makedirs(out, exist_ok=True)
palettes = [
    ((33,150,243),(156,39,176)), ((255,87,34),(255,193,7)),
    ((0,150,136),(63,81,181)), ((76,175,80),(0,188,212)),
    ((233,30,99),(255,152,0)), ((96,125,139),(33,33,33)),
    ((121,85,72),(255,235,59)), ((3,169,244),(0,200,83)),
    ((156,39,176),(233,30,99)), ((0,172,193),(255,87,34)),
    ((63,81,181),(139,195,74)), ((255,111,0),(33,150,243)),
]
for i in range(12):
    w,h = 1600,900
    img = Image.new('RGB', (w,h), palettes[i][0])
    d = ImageDraw.Draw(img)
    c1,c2 = palettes[i]
    for y in range(h):
        t = y/(h-1)
        d.line([(0,y),(w,y)], fill=(int(c1[0]*(1-t)+c2[0]*t), int(c1[1]*(1-t)+c2[1]*t), int(c1[2]*(1-t)+c2[2]*t)))
    for _ in range(28):
        x=random.randint(0,w); y=random.randint(0,h); r=random.randint(40,220)
        d.ellipse([x-r,y-r,x+r,y+r], outline=(255,255,255), width=random.randint(2,10))
    d.rectangle([60,60,60+520,60+150], fill=(0,0,0))
    d.text((90,100), f'CAMPUS NOTIFY #{i+1}', fill=(255,255,255))
    img.save(f'{out}/{i}.jpg', quality=88, optimize=True)
print('generated', len(os.listdir(out)), 'images')
for f in sorted(os.listdir(out)):
    print(f, os.path.getsize(f'{out}/{f}'))
