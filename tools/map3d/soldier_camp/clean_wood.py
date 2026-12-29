"""camp_wood_{base,normal}.jpg: Poly Haven's rough_wood (CC0) without its cross-cut scars, which repeat on every timber."""
from PIL import Image, ImageDraw, ImageFilter
import os
ROOT=os.path.abspath(os.path.dirname(__file__)+'/../../..')
SRC=ROOT+'/assets/3D/model_wip/sources/buildings/polyhaven/rough_wood_'
OUT=ROOT+'/assets/3D/buildings/soldier_camp/camp_wood_'
#        the scar's box        rows to take the patch from
SCARS=[((560,20,870,100),150),((360,900,540,985),-150),((60,470,260,600),190),((400,340,560,400),110)]
for a,b in (('Diffuse_1k.jpg','base.jpg'),('nor_gl_1k.jpg','normal.jpg')):
    im=Image.open(SRC+a).convert('RGB')
    for box,dy in SCARS:
        src=(box[0],box[1]+dy,box[2],box[3]+dy)
        m=Image.new('L',(box[2]-box[0],box[3]-box[1]),0); ImageDraw.Draw(m).rectangle((16,16,m.width-17,m.height-17),fill=255)
        im.paste(im.crop(src),box[:2],m.filter(ImageFilter.GaussianBlur(9)))
    im.save(OUT+b,quality=95)
