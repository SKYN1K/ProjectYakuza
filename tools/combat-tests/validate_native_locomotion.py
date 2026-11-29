from pathlib import Path
import sys,json,hashlib,zipfile,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from locomotion_math import read,locals_at
report=json.loads((root/'combat/ProjectYakuza/docs/native-locomotion.json').read_text())
work=root/'tools/native-locomotion-check';work.mkdir(exist_ok=True);checks=0;body=0;travel=0
with zipfile.ZipFile(root/'dist/ProjectYakuza-B42-v1.2.11.zip')as archive:
    for row in report['clips']:
        mod=root/'combat'/row['mod'];path=mod/row['clip'];native=Path(row['native'])
        assert hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256']
        assert hashlib.sha256(native.read_bytes()).hexdigest()==row['nativeSha256']
        _,bones,anim,_=read(path);_,nb,na,_=read(native);end=row['nativeCycleTicks']
        before=work/path.name;old=row['clip'].replace('RunSlow.x','Run.x');before.write_bytes(archive.read(row['mod']+'/'+old));_,bb,ba,_=read(before)
        delta=locals_at(nb,na,end)['Translation_Data'].translation-locals_at(nb,na,0)['Translation_Data'].translation
        for t in row['ticks']:
            pose=locals_at(bones,anim,t);original=locals_at(bb,ba,t)
            for bone in pose:
                if bone=='Translation_Data':continue
                assert max(abs(pose[bone][i][j]-original[bone][i][j])for i in range(4)for j in range(4))<1e-8,(path.name,t,bone)
                body+=1
        duration=row['ticks'][-1]
        for tick in range(0,duration+1,40):
            cycle=tick//end;expected=locals_at(nb,na,tick-cycle*end)['Translation_Data'];expected.translation+=delta*cycle
            actual=locals_at(bones,anim,tick)['Translation_Data']
            error=max(abs(actual[i][j]-expected[i][j])for i in range(4)for j in range(4));travel=max(travel,error)
            assert error<.00001,(path.name,tick,error)
            checks+=1
for row in report['selectors']:
    mod=root/'combat'/row['mod'];node=E.parse(mod/row['path']).getroot();native=E.parse(row['native']).getroot()
    assert node.findtext('m_SpeedScale')==native.findtext('m_SpeedScale')
    for a,b in zip(node.findall('m_2DBlends'),native.findall('m_2DBlends')):
        assert a.findtext('m_SpeedScale')==b.findtext('m_SpeedScale')
        if float(b.findtext('m_XPos'))==0:assert a.findtext('m_AnimName').startswith('ProjectYakuza_')
        checks+=1
    assert not any(c.findtext('m_Name')in ['isTurningAround','isTurning90']for c in node.findall('m_Conditions'))
    checks+=1
output={'version':'1.2.14','nativeTravelAndSpeedChecks':checks,'unchangedBodyMatrices':body,'maximumNativeTravelMatrixError':travel,'visualAudioAssetsGenerated':False,'operation':'Native elapsed-time displacement, exact native selector speeds and preserved pre-update original body poses. Healthy low-speed/corner blends retain custom body clips.'}
(root/'combat/ProjectYakuza/docs/native-locomotion-validation-1.2.14.json').write_text(json.dumps(output,indent=2)+'\n')
print('PASS',checks,'native travel/speed/corner contracts and',body,'unchanged original body matrices; maximum error',travel)
