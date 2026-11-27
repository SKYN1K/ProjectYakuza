from pathlib import Path
import hashlib,io,json
from PIL import Image
from y5_source_assets import entry

root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama';destination=mod/'42/media/textures/ProjectYakuza/AkiyamaHUD'
archive=Path('F:/SteamLibrary/steamapps/common/Yakuza 5/main/data/2dpar/sprite.par');rows=[]
for name in ['2d_cf_life_gauge_life','2d_cf_life_gauge_life02','2d_cf_life_gauge_life_end']:
    data,record=entry(archive,name+'.dds');original=Image.open(io.BytesIO(data)).convert('RGBA');path=destination/(name+'.png');original.save(path,optimize=True)
    decoded=Image.open(path).convert('RGBA');assert decoded.size==original.size and decoded.tobytes()==original.tobytes()
    rows.append({'entry':record,'output':path.relative_to(mod).as_posix(),'size':list(decoded.size),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'rgbaSha256':hashlib.sha256(decoded.tobytes()).hexdigest()})
(mod/'docs/y5-hud-gauges.json').write_text(json.dumps({'operation':'Approved conversion of original Yakuza 5 gauge DDS files to lossless PNG at native dimensions. No resized, synthesized or recolored asset pixels. Original Heat begin/end caps are reused. Frame layout and readable stat labels remain runtime UI geometry and native text, since no single finished HUD image or label strip was found.','assets':rows},indent=2)+'\n')
print('PASS',len(rows),'original-size Y5 gauge textures with identical RGBA pixels')
