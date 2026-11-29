from pathlib import Path
import sys,json,hashlib,xml.etree.ElementTree as E

root=Path(__file__).resolve().parents[2];sys.path.insert(0,str(Path(__file__).parent))
from locomotion_math import read,locals_at,blocks,write
native=Path('F:/SteamLibrary/steamapps/common/ProjectZomboid/media');records=[];selectors=[]
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
for identifier,prefix in [('ProjectYakuza','ProjectYakuza_DD_'),('ProjectYakuzaAkiyama','ProjectYakuza_Akiyama_')]:
    mod=root/'combat'/identifier;clips=mod/'42/media/anims_X/Bob'
    for label,base in [('Run','Bob_Run'),('Sprint','Bob_Sprint'),('RunSlow','Bob_Walk')]:
        source=clips/(prefix+('Run'if label=='RunSlow'else label)+'.x');target=clips/(prefix+label+'.x')
        text,bones,anim,spans=read(source);original=(native/'anims_X/Bob'/(base+'.x'));_,nb,na,_=read(original)
        times=sorted({t for curves in anim.values()for keys in curves.values()for t,_ in keys})
        end=max(t for curves in na.values()for keys in curves.values()for t,_ in keys)
        first=locals_at(nb,na,0)['Translation_Data'];delta=locals_at(nb,na,end)['Translation_Data'].translation-first.translation
        values=[];maximum=0
        for t in times:
            pose=locals_at(bones,anim,t);cycle=t//end;phase=t-cycle*end
            travel=locals_at(nb,na,phase)['Translation_Data'];travel.translation+=delta*cycle
            pose['Translation_Data']=travel;values.append(pose)
        write(target,text,{'Translation_Data':spans['Translation_Data']},{'Translation_Data':blocks(bones,values,times,None)['Translation_Data']},prefix+label)
        _,afterBones,after,_=read(target)
        for t in times:
            before=locals_at(bones,anim,t);current=locals_at(afterBones,after,t)
            for bone in before:
                if bone!='Translation_Data':maximum=max(maximum,max(abs(before[bone][i][j]-current[bone][i][j])for i in range(4)for j in range(4)))
        assert maximum<1e-8
        records.append({'mod':identifier,'clip':target.relative_to(mod).as_posix(),'sha256':sha(target),'native':str(original),'nativeSha256':sha(original),'ticks':times,'nativeCycleTicks':end,'maximumBodyMatrixChange':maximum,'nativeTravelPerSecond':list(delta/(end/4800))})
    for group,label in [('run','Run'),('sprint','Sprint')]:
        path=mod/'42/media/AnimSets/player'/group/(prefix+'Locomotion'+label+'.xml');node=E.parse(path).getroot()
        template=E.parse(native/'AnimSets/player'/group/('default'+label+'.xml')).getroot()
        node.find('m_SpeedScale').text=template.findtext('m_SpeedScale')
        node.find('m_BlendTime').text='.18'
        node.find('m_BlendOutTime').text='.18'
        sync=node.find('m_SyncTrackingEnabled')
        if sync is None:sync=E.SubElement(node,'m_SyncTrackingEnabled')
        sync.text='true'
        for blend,original in zip(node.findall('m_2DBlends'),template.findall('m_2DBlends')):
            blend.find('m_SpeedScale').text=original.findtext('m_SpeedScale')
            if float(original.findtext('m_XPos'))==0:
                name=original.findtext('m_AnimName');blend.find('m_AnimName').text=prefix+({'Bob_Walk':'RunSlow','Bob_Run':'Run','Bob_Sprint':'Sprint'}[name])
        for condition in list(node.findall('m_Conditions')):
            if condition.findtext('m_Name')=='isTurningAround':node.remove(condition)
        if not any(c.findtext('m_Name')=='ProjectYakuzaRestedRun'for c in node.findall('m_Conditions')):
            condition=E.SubElement(node,'m_Conditions')
            for key,value in [('m_Name','ProjectYakuzaRestedRun'),('m_Type','BOOL'),('m_Value','true')]:E.SubElement(condition,key).text=value
        E.indent(node,space='  ');E.ElementTree(node).write(path,encoding='utf-8',xml_declaration=True)
        selectors.append({'mod':identifier,'path':path.relative_to(mod).as_posix(),'sha256':sha(path),'native':str(native/'AnimSets/player'/group/('default'+label+'.xml'))})
report={'operation':'Original custom body poses and timing retained. Only Translation_Data is copied from native Bob_Walk/Run/Sprint at the same elapsed seconds, repeating native displacement without rescaling. Healthy slow-run blends reuse the original custom run body with native walking travel; sprint recovery uses custom running with native running travel. Native node and blend speed values retained. Turn flags do not deselect the style base. Matching 180 ms fades and native stride synchronization keep run/sprint and fatigue blends coherent. Injury, fatigue, trees, burden, aiming and weapon guards remain.','clips':records,'selectors':selectors}
(root/'combat/ProjectYakuza/docs/native-locomotion.json').write_text(json.dumps(report,indent=2)+'\n')
for identifier,manifest in [('ProjectYakuza','locomotion-assets.json'),('ProjectYakuza','style-travel-assets.json'),('ProjectYakuzaAkiyama','y5-locomotion.json')]:
    mod=root/'combat'/identifier;path=mod/'docs'/manifest;data=json.loads(path.read_text())
    for row in data['clips']:
        match=next((x for x in records if x['mod']==identifier and x['clip']==row['output']),None)
        if match:
            row['sha256']=match['sha256'];row['nativeTravel']='native-locomotion.json in core documentation'
            if 'nativeTravelScale'in row:row['nativeTravelScale']=1
            if 'runSpeedScale'in row:row['runSpeedScale']=.8
    for row in data.get('selectors',[]):
        if (mod/row['path']).is_file():row['sha256']=sha(mod/row['path'])
    data['travelOverride']='Native elapsed-time travel and native selector speeds: core docs/native-locomotion.json.'
    path.write_text(json.dumps(data,indent=2)+'\n')
print('PASS',len(records),'native-speed travel tracks with unchanged body matrices and',len(selectors),'corner-stable selectors')
