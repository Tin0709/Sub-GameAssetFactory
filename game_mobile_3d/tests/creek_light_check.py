"""Compare native 045 isolates and lamp pairs with Pillow. No image editing."""
from pathlib import Path
from PIL import Image, ImageChops, ImageStat
import sys

root = Path(sys.argv[1])


def frame(key):
    with Image.open(root/(key+".webp")) as f:
        return f.convert("L")


def delta(prefix):
    for ref, name in [("03","roof"),("06","back")]:
        d = ImageChops.difference(frame(prefix+"/"+ref),frame(prefix+"/"+name+"_use_zones"))
        mae = ImageStat.Stat(d).mean[0]
        print(name,"MAE",round(mae,5))
        assert mae < .1, "interior field visible through envelope"


def light(label, name, mode, area):
    def mean(idx):
        img = frame("after_bulbs/"+name+str(idx))
        size = img.size*2
        return ImageStat.Stat(img.crop(tuple(round(x*n) for x,n in zip(area,size)))).mean[0]
    off, on = mean(4), mean(mode)
    print(label,round(off,1),round(on,1))
    assert on-off > 8, label


delta("after_isolate")
light("wall/ceiling","room",1,(.60,.35,.84,.55))
light("wall/table","lamp",2,(.16,.22,.28,.55))
light("nightstand","lamp",2,(.34,.555,.42,.602))
light("jade/room","jade",0,(.462,.345,.53,.606))
light("staff","out",3,(.35,.37,.42,.59))
