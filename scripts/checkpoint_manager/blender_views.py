"""Open existing Blender libraries with their matching UI bootstrap."""
from pathlib import Path
import os
import subprocess


VIEW_LABELS = {'animation': 'Animation MD2', 'sabre': 'Valorie + Sabre', 'grass': 'Cỏ MD2', 'showcase': 'Animation Showcase',
               'actions_stuff': 'Actions & Stuff', 'actions_stuff_113': 'Actions & Stuff 1.13',
               'tacz': 'TaCZ · Gun Animations', 'building': 'Building', 'building_asset': 'Building Asset',
               'skin': 'Skin', 'player_asset': 'Player Asset', 'guns_animation': 'Guns Animation', 'zombies': 'Zombies'}


class BlenderViewLauncher:
    def __init__(self, state_dir, research_root=None, blender_exe=None, project_root=None):
        self.state_dir = Path(state_dir)
        self.auto_connect = False
        self.research_root = Path(research_root) if research_root else Path.home() / 'Desktop' / 'MD2 Research'
        self.project_root = Path(project_root) if project_root else Path(__file__).resolve().parents[2]
        self.blender_exe = Path(blender_exe) if blender_exe else Path('C:/Program Files/Blender Foundation/Blender 5.2/blender.exe')
        self.views = {
            'animation': (self.research_root / 'blender/MD2_Animation_Library_BrowserFixed.blend',
                          self.research_root / 'scripts/md2_blender_library.py'),
            'sabre': (self.research_root / 'blender/prototype_sabre/MD2_Valorie_Sabre_Source_Showcase.blend',
                      self.research_root / 'blender/prototype_sabre/source_preview_ui.py'),
            'grass': (self.research_root / 'graphics_vfx/depth/environment/MD2_Environment_Depth_Reference.blend',
                      self.research_root / 'graphics_vfx/depth/environment/overworld/open_grass_review.py'),
            'showcase': (self.project_root / 'blender/animation/showcase/Animation_Showcase.blend',
                         self.project_root / 'scripts/load_showcase_ui.py'),
            'actions_stuff': (self.project_root.parent / 'ACT-Research/blender/Actions_Stuff_Animation_Library.blend',
                              self.project_root.parent / 'ACT-Research/scripts/bootstrap.py'),
            'actions_stuff_113': (self.project_root.parent / 'ACT-Research-1.13/blender/Actions_Stuff_1.13.blend',
                                  self.project_root.parent / 'ACT-Research-1.13/scripts/bootstrap.py'),
            'tacz': (self.project_root.parent / 'TaCZ-Research/blender/TaCZ_Animation_Library.blend',
                     self.project_root.parent / 'TaCZ-Research/scripts/bootstrap.py'),
            'building': (self.project_root.parent / 'Blender BackUp/Building/Building.blend', None),
            'building_asset': (self.project_root.parent / 'Blender BackUp/Building Asset/Building Asset.blend', None),
            'skin': (self.project_root.parent / 'Blender BackUp/Skin/Skin.blend', None),
            'player_asset': (self.project_root.parent / 'Blender BackUp/Player Asset/Player Asset.blend', None),
            'guns_animation': (self.project_root.parent / 'Blender BackUp/Guns Animation/Guns Animation.blend', None),
            'zombies': (self.project_root.parent / 'Blender BackUp/Zombies/Zombies.blend', None),
        }

    def _view(self, key):
        if key not in self.views:
            raise ValueError('Lối tắt Blender không hợp lệ.')
        return self.views[key]

    def blend_path(self, key):
        return self._view(key)[0]

    def open(self, key):
        blend, script = self._view(key)
        for path in (self.blender_exe, blend, script):
            if path is not None and not path.is_file():
                raise FileNotFoundError('Không tìm thấy: ' + str(path))
        self.state_dir.mkdir(parents=True, exist_ok=True)
        # Match the existing .cmd launchers, directly: no intermediate cmd.exe
        # console, no --background, and no saves or modifications to the blend.
        with (self.state_dir / f'blender-{key}-launch.log').open('ab') as output:
            args = [str(self.blender_exe)]
            if key in ('showcase', 'actions_stuff', 'actions_stuff_113', 'tacz', 'building_asset', 'skin', 'player_asset', 'guns_animation', 'zombies'):
                # Match each library's explicit launcher without global autoexec.
                args += ['--factory-startup', '--disable-autoexec']
            elif key == 'building':
                # Use the user's Asset Browser preferences for the Building library.
                args.append('--disable-autoexec')
            args.append(str(blend))
            if script is not None:
                args += ['--python', str(script)]
            options = {}
            if self.auto_connect:
                args += ['--python', str(self.project_root / 'scripts/start_blender_mcp.py')]
                options['env'] = dict(os.environ, DEVDOCK_VIEW=str(self.state_dir),
                                      BLENDER_MCP_HOST='localhost', BLENDER_MCP_PORT='9876')
            process = subprocess.Popen(args,
                                       cwd=blend.parent, stdin=subprocess.DEVNULL,
                                       stdout=output, stderr=subprocess.STDOUT,
                                       creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0), **options)
        return process.pid
