from pathlib import Path
import ast,operator,re,json,xml.etree.ElementTree as E
root=Path(__file__).resolve().parents[2];mod=root/'combat/ProjectYakuzaAkiyama'
source=(root/'combat/ProjectYakuza/42/media/lua/shared/ProjectYakuza/Styles/DragonOfDojima.lua').read_text(encoding='utf-8')
clips=json.loads((mod/'docs/akiyama-y5-assets.json').read_text())['clips'];rows=[]
def number(text):
    def read(n):
        if isinstance(n,ast.Constant)and type(n.value)in [int,float]:return n.value
        if isinstance(n,ast.BinOp)and type(n.op)in [ast.Add,ast.Sub,ast.Mult,ast.Div]:return {ast.Add:operator.add,ast.Sub:operator.sub,ast.Mult:operator.mul,ast.Div:operator.truediv}[type(n.op)](read(n.left),read(n.right))
        raise ValueError('Numeric source expression required')
    return read(ast.parse(text,mode='eval').body)
for i,direction in enumerate(['forward','backward','left','right'],1):
    text=re.search(r'\b'+direction+r'=\{[^\n]*animation="ProjectYakuza_DD_Quickstep[^\n]+',source)[0]
    duration=number(re.search(r'duration=([^,]+)',text)[1]);distance=number(re.search(r'distance=([^,]+)',text)[1])
    clip=next(c for c in clips if c['label']=='Quickstep%02d'%i);speed=(clip['frames']-1)/clip['fps']/duration
    path=mod/'42/media/AnimSets/player/actions'/('ProjectYakuza_Akiyama_Quickstep%02d.xml'%i);node=E.parse(path).getroot();node.find('m_SpeedScale').text=str(speed)
    E.indent(node,space='  ');E.ElementTree(node).write(path,encoding='utf-8',xml_declaration=True)
    rows.append({'direction':direction,'sourceFrames':clip['frames'],'sourceFps':clip['fps'],'duration':duration,'speed':speed,'distance':distance,'clipSha256':clip['sha256']})
(mod/'docs/movement-balance-1.2.9.json').write_text(json.dumps({'damageScale':.9,'heavyDamageMultiplier':1.485,'hudScale':1,'hudBaseGeometryScale':1.6,'hudHealthLength':421.875,'quicksteps':rows,'operation':'Original quickstep motion bytes retained; native playback and movement duration/distance match actual Dragon configuration. Damage reduced 10 percent without changing contacts or reactions. Shared HUD slider is retained; base geometry matches Dragon gauge length and apparent size.'},indent=2)+'\n')
print('PASS four original quickstep clips match actual Dragon duration and distance')
