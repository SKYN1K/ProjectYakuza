from pathlib import Path
import argparse,hashlib,importlib.util,json,re,shutil
ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('combat_install',ROOT/'tools/Install-CombatUpdate.py')
installer=importlib.util.module_from_spec(spec);spec.loader.exec_module(installer)
contained=installer.contained
files_at=installer.files_at
matches=installer.matches

def install(version,zomboid,backup,stage_source,mods,steam_mods=None):
    assert re.fullmatch(r'\d+\.\d+(?:\.\d+)?',version)
    zomboid=Path(zomboid).resolve();backup=Path(backup).resolve();stage_source=Path(stage_source).resolve()
    assert not backup.is_relative_to(zomboid)
    assert set(mods)=={'ProjectYakuza','ProjectYakuzaAkiyama'}
    payloads={identifier:installer.package.runtime_files(source,release=identifier=='ProjectYakuza')for identifier,source in mods.items()}
    for identifier,source in mods.items():
        info=(Path(source)/'42/mod.info').read_text();assert re.search(r'^id='+re.escape(identifier)+r'\s*$',info,re.M)and'version='+version in info
        if identifier!='ProjectYakuza':assert re.search(r'^require=ProjectYakuza\s*$',info,re.M)
        assert matches(stage_source/('Contents/mods/'+identifier),payloads[identifier])
    expected={('Contents/mods/'+identifier+'/'+name)for identifier,files in payloads.items()for name in files}|{'preview.png','workshop.txt'}
    assert files_at(stage_source).keys()==expected
    steam_targets={}
    if steam_mods is not None:
        steam_mods=Path(steam_mods).resolve()
        assert steam_mods.is_dir()and steam_mods.name=='mods'and steam_mods.parent.name.isdigit()and steam_mods.parent.parent.name=='108600'
        assert steam_mods.parent.parent.parent.name=='content'and steam_mods.parent.parent.parent.parent.name=='workshop'
        for identifier in payloads:
            target=contained(steam_mods,steam_mods/identifier)
            if not target.exists():continue
            assert re.search(r'^id='+identifier+r'\s*$',(target/'42/mod.info').read_text(),re.M)
            steam_targets[identifier]=target
        assert 'ProjectYakuza'in steam_targets,'The selected Steam item does not contain the core mod'
    workshop=contained(zomboid,zomboid/'Workshop');desired=contained(workshop,workshop/('ProjectYakuza-v'+version));stages=[]
    if workshop.exists():
        for stage in workshop.iterdir():
            if not stage.is_dir():continue
            contained(workshop,stage)
            payload=stage/'Contents/mods'
            if not(payload/'ProjectYakuza/42/mod.info').is_file():continue
            assert {p.name for p in payload.iterdir()}<=payloads.keys(),'Unrelated mods in Workshop stage'
            for identifier in {p.name for p in payload.iterdir()}:
                assert re.search(r'^id='+identifier+r'\s*$',(payload/identifier/'42/mod.info').read_text(),re.M)
            stages.append(stage)
    assert len(stages)<=1,'Multiple existing core Workshop stages; no files changed'
    old=stages[0]if stages else None
    assert not desired.exists()or old==desired,'Destination stage already exists'
    metadata={name:(old/name).read_bytes()if old and(old/name).is_file()else(stage_source/name).read_bytes()for name in ['preview.png','workshop.txt']}
    plans=[]
    for identifier,files in payloads.items():
        targets=[('mods',zomboid/'mods'/identifier),('workshop',(old or desired)/'Contents/mods'/identifier)]
        if identifier in steam_targets:targets.append(('steam',steam_targets[identifier]))
        for label,folder in targets:
            contained(steam_mods if label=='steam'else zomboid,folder);existing=files_at(folder)
            changed={name:path for name,path in existing.items()if name not in files or path.read_bytes()!=files[name].read_bytes()}
            for name,path in changed.items():
                saved=contained(backup,backup/label/identifier/name)
                assert not saved.exists()or saved.read_bytes()==path.read_bytes(),'Backup differs from installed file'
            plans.append((identifier,label,folder,existing,changed))
    backed=0
    for identifier,label,folder,existing,changed in plans:
        for name,path in changed.items():
            saved=contained(backup,backup/label/identifier/name);saved.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(path,saved);assert saved.read_bytes()==path.read_bytes();backed+=1
    if old and old!=desired:
        assert old.resolve().is_relative_to(workshop)and desired.resolve().is_relative_to(workshop)
        old.rename(desired)
    written=0
    for identifier,label,folder,existing,changed in plans:
        target=steam_targets[identifier]if label=='steam'else zomboid/'mods'/identifier if label=='mods'else desired/'Contents/mods'/identifier
        contained(steam_mods if label=='steam'else zomboid,target);files=payloads[identifier]
        for name,source in files.items():
            output=contained(target,target/name)
            if output.exists()and output.read_bytes()==source.read_bytes():continue
            output.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(source,output);written+=1
        for name in existing.keys()-files.keys():contained(target,target/name).unlink()
        (target/'common').mkdir(parents=True,exist_ok=True);assert matches(target,files)
    for name,data in metadata.items():
        target=contained(desired,desired/name);target.write_bytes(data);assert target.read_bytes()==data
    assert files_at(desired).keys()==expected
    for stage in workshop.iterdir():
        if(stage/'Contents/mods/ProjectYakuza').exists():assert stage==desired
    return {'version':version,'mods':{key:len(files)for key,files in payloads.items()},'written':written,'backedUp':backed,'installed':str(zomboid/'mods'),'workshop':str(desired),'steamTargets':[str(target)for target in steam_targets.values()],'verified':True,'workshopMetadataPreserved':True}

def main():
    p=argparse.ArgumentParser();p.add_argument('--version',required=True);p.add_argument('--zomboid-root',type=Path,default=Path.home()/'Zomboid');p.add_argument('--steam-mods',type=Path);args=p.parse_args()
    report=install(args.version,args.zomboid_root,ROOT/'combat/backups'/('before-'+args.version),ROOT/'dist/Workshop'/('ProjectYakuza-v'+args.version),{key:ROOT/'combat'/key for key in ['ProjectYakuza','ProjectYakuzaAkiyama']},args.steam_mods)
    (ROOT/'tools'/('install-combat-'+args.version+'.json')).write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))

if __name__=='__main__':main()
