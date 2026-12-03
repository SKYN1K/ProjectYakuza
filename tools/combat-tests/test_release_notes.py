from pathlib import Path
import importlib.util,unittest

root=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('release_notes',root/'tools/Extract-ReleaseNotes.py');notes=importlib.util.module_from_spec(spec);spec.loader.exec_module(notes)

class ReleaseNotesTests(unittest.TestCase):
    def test_selected_section(self):
        source='# v1.2.19\n\n- New grabs.\n\n## Validation\nPassed.\n\n# v1.2.18\n\n- Old weapons.\n'
        self.assertEqual(notes.version_notes(source,'1.2.19'),'- New grabs.\n\n## Validation\nPassed.\n')
        self.assertEqual(notes.version_notes(source,'v1.2.18'),'- Old weapons.\n')

    def test_invalid_missing_duplicate_and_empty_sections(self):
        for source,version in [('# v1\nOriginal.\n','1.2'),('# v1\nOne.\n# v1\nTwo.\n','1'),('# v1\n\n# v2\nTwo.\n','1'),('# v1\nOne.\n','../1')]:
            with self.subTest(source=source,version=version):
                with self.assertRaises(ValueError):notes.version_notes(source,version)

    def test_all_current_versions_are_isolated(self):
        source=(root/'combat/ProjectYakuza/docs/RELEASE_NOTES.md').read_text(encoding='utf-8')
        import re
        for version in re.findall(r'^# (v\d+(?:\.\d+){0,2})\s*$',source,re.M):
            body=notes.version_notes(source,version)
            self.assertTrue(body.strip())
            self.assertIsNone(re.search(r'^# v\d',body,re.M))

if __name__=='__main__':unittest.main()
