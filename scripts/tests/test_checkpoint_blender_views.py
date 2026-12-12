"""Validate launch contracts without starting extra Blender instances."""
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
try:
    from checkpoint_manager.blender_views import BlenderViewLauncher
except ImportError:
    BlenderViewLauncher = None


class BlenderViewTests(unittest.TestCase):
    def setUp(self):
        self.assertIsNotNone(BlenderViewLauncher, 'Blender view launcher not implemented')
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.research = self.root / 'MD2 Research'
        self.project = self.root / 'GameAssetFactory'
        self.blender = self.root / 'Program Files' / 'Blender' / 'blender.exe'
        self.blender.parent.mkdir(parents=True)
        self.blender.write_bytes(b'fixture')
        for name in ['blender/MD2_Animation_Library_BrowserFixed.blend', 'scripts/md2_blender_library.py',
                     'blender/prototype_sabre/MD2_Valorie_Sabre_Source_Showcase.blend',
                     'blender/prototype_sabre/source_preview_ui.py',
                     'graphics_vfx/depth/environment/MD2_Environment_Depth_Reference.blend',
                     'graphics_vfx/depth/environment/overworld/open_grass_review.py']:
            path = self.research / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b'fixture')
        for name in ['blender/animation/showcase/Animation_Showcase.blend', 'scripts/load_showcase_ui.py']:
            path = self.project / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b'fixture')
        self.actions = self.root / 'ACT-Research'
        for name in ['blender/Actions_Stuff_Animation_Library.blend', 'scripts/bootstrap.py']:
            path = self.actions / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b'fixture')
        self.launcher = BlenderViewLauncher(self.root / 'state', self.research, self.blender, project_root=self.project)

    def test_actions_stuff_opens_external_library_with_required_bootstrap(self):
        blend = self.actions / 'blender/Actions_Stuff_Animation_Library.blend'
        with patch('subprocess.Popen') as launch:
            launch.return_value.pid = 9876
            self.assertEqual(self.launcher.open('actions_stuff'), 9876)
        self.assertEqual(launch.call_args.args[0], [str(self.blender), '--factory-startup', '--disable-autoexec',
            str(blend), '--python', str(self.actions / 'scripts/bootstrap.py')])
        self.assertEqual(self.launcher.blend_path('actions_stuff'), blend)
        self.assertFalse(launch.call_args.kwargs.get('shell', False))

    def test_actions_stuff_113_opens_a_separate_library(self):
        root = self.root / 'ACT-Research-1.13'
        blend = root / 'blender/Actions_Stuff_1.13.blend'
        script = root / 'scripts/bootstrap.py'
        for path in (blend, script):
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        with patch('subprocess.Popen') as launch:
            launch.return_value.pid = 113
            self.assertEqual(self.launcher.open('actions_stuff_113'), 113)
        self.assertEqual(launch.call_args.args[0], [str(self.blender), '--factory-startup',
            '--disable-autoexec', str(blend), '--python', str(script)])
        self.assertEqual(self.launcher.blend_path('actions_stuff_113'), blend)
        self.assertEqual(self.launcher.blend_path('actions_stuff'),
                         self.actions / 'blender/Actions_Stuff_Animation_Library.blend')

    def test_missing_actions_stuff_bootstrap_does_not_launch(self):
        (self.actions / 'scripts/bootstrap.py').unlink()
        with patch('subprocess.Popen') as launch:
            with self.assertRaises(FileNotFoundError):
                self.launcher.open('actions_stuff')
            launch.assert_not_called()

    def test_local_asset_libraries_open_without_bootstrap(self):
        for key, label in (('building_asset', 'Building Asset'), ('skin', 'Skin'),
                           ('player_asset', 'Player Asset'), ('zombies', 'Zombies')):
            with self.subTest(key=key):
                blend = self.root / 'Blender BackUp' / label / f'{label}.blend'
                blend.parent.mkdir(parents=True)
                blend.touch()
                self.assertEqual(self.launcher.blend_path(key), blend)
                with patch('subprocess.Popen') as launch:
                    launch.return_value.pid = 123
                    self.assertEqual(self.launcher.open(key), 123)
                self.assertEqual(launch.call_args.args[0],
                                 [str(self.blender), '--factory-startup', '--disable-autoexec', str(blend)])
                self.assertEqual(launch.call_args.kwargs['cwd'], blend.parent)

    def test_building_opens_with_user_preferences_for_the_asset_browser(self):
        blend = self.root / 'Blender BackUp/Building/Building.blend'
        blend.parent.mkdir(parents=True)
        blend.touch()
        self.assertEqual(self.launcher.blend_path('building'), blend)
        with patch('subprocess.Popen') as launch:
            launch.return_value.pid = 4321
            self.assertEqual(self.launcher.open('building'), 4321)
        self.assertEqual(launch.call_args.args[0], [str(self.blender), '--disable-autoexec', str(blend)])
        self.assertEqual(launch.call_args.kwargs['cwd'], blend.parent)

    def test_each_view_opens_its_existing_blend_with_matching_ui_script(self):
        expected = {
            'animation': ['blender/MD2_Animation_Library_BrowserFixed.blend', 'scripts/md2_blender_library.py'],
            'sabre': ['blender/prototype_sabre/MD2_Valorie_Sabre_Source_Showcase.blend', 'blender/prototype_sabre/source_preview_ui.py'],
            'grass': ['graphics_vfx/depth/environment/MD2_Environment_Depth_Reference.blend', 'graphics_vfx/depth/environment/overworld/open_grass_review.py'],
        }
        for key, files in expected.items():
            with self.subTest(key=key):
                launches = []
                class Process:
                    pid = 1234
                    def __init__(self, args, **kwargs):
                        launches.append((args, kwargs))
                with patch('subprocess.Popen', Process):
                    self.assertEqual(self.launcher.open(key), 1234)
                args, kwargs = launches[0]
                self.assertEqual(args, [str(self.blender), str(self.research / files[0]), '--python', str(self.research / files[1])])
                self.assertNotIn('--background', args)
                self.assertFalse(kwargs.get('shell', False))
                self.assertEqual(Path(kwargs['cwd']), (self.research / files[0]).parent)
        with patch('subprocess.Popen') as launch:
            launch.return_value.pid = 5678
            self.assertEqual(self.launcher.open('showcase'), 5678)
        self.assertEqual(launch.call_args.args[0], [str(self.blender), '--factory-startup', '--disable-autoexec',
            str(self.project / 'blender/animation/showcase/Animation_Showcase.blend'), '--python',
            str(self.project / 'scripts/load_showcase_ui.py')])
        self.assertEqual(self.launcher.blend_path('showcase'), self.project / 'blender/animation/showcase/Animation_Showcase.blend')

    def test_missing_ui_script_is_reported_before_launch(self):
        (self.research / 'blender/prototype_sabre/source_preview_ui.py').unlink()
        with self.assertRaises(FileNotFoundError):
            self.launcher.open('sabre')
        self.assertFalse((self.root / 'state').exists())

    def test_unknown_shortcut_does_not_launch_anything(self):
        with self.assertRaises(ValueError):
            self.launcher.open('unknown')
        self.assertFalse((self.root / 'state').exists())


if __name__ == '__main__':
    unittest.main()
