# GameAssetFactory

Source repository for Cyan Sanctum, the GameAssetFactory mobile game project.

- [Godot project](game_mobile_3d/project.godot)
- [WorldMap](game_mobile_3d/scenes/WorldMap.tscn) and [MechanicLab](game_mobile_3d/scenes/dev/MechanicLab.tscn)
- [Gameplay scripts](game_mobile_3d/scripts), [shaders](game_mobile_3d/materials), [developer tools](scripts), and [documentation](docs)

After cloning, enable the source policy hooks with `git config core.hooksPath .githooks`. The hooks check both staged files and outgoing commits.

The local GameAssetFactory workspace can run the game and commit or push source directly to this repository. Godot scenes use local models, textures, audio, and research bundles. These assets and Blender projects stay in the workspace, and a fresh clone needs local assets to run those scenes.
