from pathlib import Path
import importlib.util,tempfile,unittest,zipfile
root=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('bundle',root/'tools/Install-CombatBundle.py');bundle=importlib.util.module_from_spec(spec);spec.loader.exec_module(bundle)
package=bundle.installer.package

class BundleTests(unittest.TestCase):
    def prepare(self,folder):
        base=Path(folder);stage=base/'stage';mods={}
        for identifier in ['ProjectYakuza','ProjectYakuzaAkiyama']:
            source=base/'source'/identifier;mods[identifier]=source
            values={'42/mod.info':'id='+identifier+'\nversion=1.2.0\n'+('require=ProjectYakuza\n'if identifier!='ProjectYakuza'else''),'42/media/lua/shared/Test.lua':'return true\n'}
            for name,text in values.items():
                for path in [source/name,stage/'Contents/mods'/identifier/name]:path.parent.mkdir(parents=True,exist_ok=True);path.write_text(text)
        (stage/'preview.png').write_bytes(b'supplied preview');(stage/'workshop.txt').write_bytes(b'version=1\nvisibility=private\n')
        return base,stage,mods

    def test_upgrade_single_mod_stage_backs_up_only_changed_files(self):
        with tempfile.TemporaryDirectory()as folder:
            base,stage,mods=self.prepare(folder);game=base/'Zomboid';backup=base/'backups';old=game/'Workshop/ProjectYakuza-v1.1.4'
            previous=b'id=ProjectYakuza\nversion=1.1.4\n'
            for target in [game/'mods/ProjectYakuza',old/'Contents/mods/ProjectYakuza']:
                (target/'42/media/lua/shared').mkdir(parents=True);(target/'42/mod.info').write_bytes(previous);(target/'42/media/lua/shared/Test.lua').write_text('return true\n')
            (old/'preview.png').write_bytes(b'original supplied preview');(old/'workshop.txt').write_bytes(b'id=123456\nvisibility=private\n')
            voice=game/'mods/SeparateVoice/untouched.dat';voice.parent.mkdir(parents=True);voice.write_bytes(b'voice')
            result=bundle.install('1.2.0',game,backup,stage,mods)
            self.assertTrue(result['verified']);self.assertEqual(result['backedUp'],2);self.assertFalse(old.exists())
            self.assertEqual(len(list(backup.rglob('mod.info'))),2);self.assertFalse(list(backup.rglob('Test.lua')))
            current=game/'Workshop/ProjectYakuza-v1.2.0'
            self.assertEqual((current/'workshop.txt').read_bytes(),b'id=123456\nvisibility=private\n')
            self.assertEqual((current/'preview.png').read_bytes(),b'original supplied preview');self.assertEqual(voice.read_bytes(),b'voice')
            for identifier in mods:
                self.assertTrue(bundle.matches(game/'mods'/identifier,package.runtime_files(mods[identifier])))
                self.assertTrue(bundle.matches(current/'Contents/mods'/identifier,package.runtime_files(mods[identifier])))
            repeat=bundle.install('1.2.0',game,backup,stage,mods)
            self.assertEqual(repeat['written'],0);self.assertEqual(repeat['backedUp'],0)

    def test_unrelated_mod_in_stage_is_rejected_before_changes(self):
        with tempfile.TemporaryDirectory()as folder:
            base,stage,mods=self.prepare(folder);game=base/'Zomboid';payload=game/'Workshop/Old/Contents/mods'
            (payload/'ProjectYakuza/42').mkdir(parents=True);(payload/'ProjectYakuza/42/mod.info').write_text('id=ProjectYakuza\n');(payload/'Unrelated').mkdir()
            with self.assertRaises(AssertionError):bundle.install('1.2.0',game,base/'backup',stage,mods)
            self.assertFalse((game/'mods').exists());self.assertFalse((base/'backup').exists())

    def test_selected_steam_copy_is_updated_without_touching_other_mods(self):
        with tempfile.TemporaryDirectory()as folder:
            base,stage,mods=self.prepare(folder);steam=base/'steamapps/workshop/content/108600/123456/mods'
            old=steam/'ProjectYakuza';(old/'42').mkdir(parents=True)
            previous=b'id=ProjectYakuza\nversion=1.1.3\n';(old/'42/mod.info').write_bytes(previous)
            other=steam/'SeparateVoice/untouched.dat';other.parent.mkdir();other.write_bytes(b'voice')
            report=bundle.install('1.2.0',base/'Zomboid',base/'backup',stage,mods,steam)
            self.assertEqual(report['steamTargets'],[str(old.resolve())])
            self.assertTrue(bundle.matches(old,package.runtime_files(mods['ProjectYakuza'])))
            self.assertEqual((base/'backup/steam/ProjectYakuza/42/mod.info').read_bytes(),previous)
            self.assertFalse((steam/'ProjectYakuzaAkiyama').exists());self.assertEqual(other.read_bytes(),b'voice')

    def test_invalid_steam_root_is_rejected_before_writes(self):
        with tempfile.TemporaryDirectory()as folder:
            base,stage,mods=self.prepare(folder);wrong=base/'mods';wrong.mkdir()
            with self.assertRaises(AssertionError):bundle.install('1.2.0',base/'Zomboid',base/'backup',stage,mods,wrong)
            self.assertFalse((base/'Zomboid').exists());self.assertFalse((base/'backup').exists())

    def test_zip_has_both_runtime_mods_and_no_authoring_files(self):
        with tempfile.TemporaryDirectory()as folder:
            base,stage,mods=self.prepare(folder)
            files={key:package.runtime_files(path)for key,path in mods.items()};archive=base/'bundle.zip';package.write_bundle_zip(archive,files)
            with zipfile.ZipFile(archive)as saved:
                self.assertEqual({n.split('/')[0]for n in saved.namelist()},set(mods))
                self.assertIn(b'require=ProjectYakuza',saved.read('ProjectYakuzaAkiyama/42/mod.info'))
                self.assertFalse(any('docs/'in n or'Voice'in n or'Emotes'in n for n in saved.namelist()))

    def test_core_runtime_does_not_require_optional_addon(self):
        core=root/'combat/ProjectYakuza/42/media/lua'
        for path in core.rglob('*.lua'):
            text=path.read_text(encoding='utf-8');self.assertNotIn('require "ProjectYakuza/Styles/Akiyama"',text)
        info=(root/'combat/ProjectYakuzaAkiyama/42/mod.info').read_text()
        self.assertIn('id=ProjectYakuzaAkiyama',info);self.assertIn('require=ProjectYakuza',info)
        for name in ['AerialCombat','FinisherChains']:
            text=(core/'shared/ProjectYakuza'/(name+'.lua')).read_text(encoding='utf-8')
            self.assertNotIn('akiyama',text.lower())

if __name__=='__main__':unittest.main()
