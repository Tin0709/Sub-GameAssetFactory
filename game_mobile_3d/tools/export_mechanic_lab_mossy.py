"""Blender background script for the private MechanicLab Mossy set.
Run on Zombies.blend with --disable-autoexec. No scene changes or .blend saves.
"""
import base64
import hashlib
import json
import os
from pathlib import Path
import wave

import aud
import bpy
import numpy as np

ROOT = Path(os.environ.get("MD2_RESEARCH_ROOT", Path.home() / "Desktop/MD2 Research"))
OUT = Path(bpy.data.filepath).parent / "Mossy Zombie/MechanicLab"
AUDIO = ROOT / "combat_audio_cache/mossy-b-v1"
NAMES = ["Briar Husk", "Bog Walker", "Leaf Drifter", "Rustcap", "Fen Keeper"]
BONES = ["Head", "Chest", "Arm.L", "Arm.R", "Leg.L", "Leg.R"]


def packed(values, dtype):
    return base64.b64encode(np.array(values, dtype=dtype).tobytes()).decode("ascii")


def pixels(obj, label):
    mat = obj.material_slots[0].material  # The bodies share mesh data, not material overrides.
    image = next(n.image for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and label in n.image.name)
    assert image.packed_file and tuple(image.size) == (64, 64)
    return np.array(image.pixels[:]).reshape(64, 64, 4)[::-1].copy()


def export_skin(name):
    scene = bpy.data.scenes["Mossy Zombie"]
    objects = [o for o in scene.objects if o.type == "MESH" and o.parent and o.parent.name == "Rig • " + name]
    body = next(o for o in objects if o.name.startswith("Body"))
    moss = next(o for o in objects if o.name.startswith("Moss"))
    skin = pixels(body, "Albedo")
    skin[:, :, 3] = pixels(body, "Eye emission")[:, :, :3].max(axis=2) > 0.01
    atlas = np.concatenate((skin, pixels(moss, "Leaves")), axis=1)
    pos, normals, uv, binds, indices = [], [], [], [], []
    for o in objects:
        # Local rest space only. Discard the lineup positions and preview pose.
        mesh = o.data
        leaf = o == moss
        for face in mesh.polygons:
            assert face.loop_total in (3, 4)
            for side in ([1, -1] if leaf else [1]):
                base = len(pos)
                for i in face.loop_indices:
                    vertex = mesh.vertices[mesh.loops[i].vertex_index]
                    bone = o.vertex_groups[max(vertex.groups, key=lambda g: g.weight).group].name
                    # Adult rig has no separate leaf bone. Attach the fronds to the head.
                    bone = "Head" if bone == "Frond" else bone
                    binds.append(BONES.index(bone))
                    x, y, z = vertex.co / 0.9
                    pos.append((x, z - (0.001476 if bone in ["Chest", "Leg.L", "Leg.R"] else 0.008018), -y))
                    x, y, z = face.normal * side
                    normals.append((x, z, -y))
                    u, v = mesh.uv_layers.active.data[i].uv
                    uv.append(((u + int(leaf)) / 2, 1 - v))
                order = [0, 2, 1, 0, 3, 2] if side == 1 else [0, 1, 2, 0, 2, 3]
                indices.extend(base + i for i in order[:3 * (face.loop_total - 2)])
    print(name, len(pos), len(indices) // 3, "triangles")
    return dict(name=name, atlas=packed(np.rint(atlas.clip(0, 1) * 255), "u1"),
                positions=packed(pos, "<f4"), normals=packed(normals, "<f4"), uv=packed(uv, "<f4"),
                binds=packed(binds, "u1"), indices=packed(indices, "<i4"))


def export_audio():
    # Bake the approved B layers once. One mono voice per cue even in a crowd.
    catalog = (ROOT / "audio/catalog-data.js").read_text(encoding="utf-8-sig")
    records = json.loads(catalog.split("=", 1)[1].strip().rstrip(";"))["records"]
    sources = {r["name"]: r for r in records if "/JungleZombie/" in r["source_file"]
               or r["name"].startswith(("sfx_prop_foliage_bushRustle-", "sfx_prop_lushVines_break-"))}

    def layer(key, pitch, db):
        r = sources[key]
        path = ROOT / r["source_file"]
        assert hashlib.sha256(path.read_bytes()).hexdigest() == r["sha256"]
        sound = aud.Sound.file(str(path))
        assert sound.specs == (48000, 1)
        x = sound.data().flatten().astype(float)
        x -= x.mean()
        x = np.interp(np.arange(0, len(x), 2 ** (pitch / 12)), np.arange(len(x)), x)
        x[:96] *= np.linspace(0, 1, 96)
        x[-960:] *= np.linspace(1, 0, 960)
        peak = np.sqrt((x[:len(x)//2400*2400].reshape(-1, 2400)**2).mean(axis=1)).max()
        return x / peak * 10 ** (db / 20)

    leaf = "sfx_prop_foliage_bushRustle-00"
    vine = "sfx_prop_lushVines_break-00"
    result = {}
    for event, count in dict(Idle=3, Aggro=3, Step=5, Attack=7, Hurt=4, Death=3).items():
        hashes = []
        for i in range(1, count + 1):
            key = f"DLC_sfx_mob_jungleZombie{event}-{i:03d}" if event != "Aggro" else f"sfx_mob_jungleZombieAggro_{i:02d}"
            main = layer(key, 0 if event == "Step" else -1.5, 0)
            accent = {"Aggro": (leaf+"3", .20, 0, -12), "Attack": (leaf+"1", .34, 0, -12),
                      "Hurt": (vine+"3", .03, 0, -10), "Death": (vine+"1", .66, -2, -8)}.get(event)
            if event == "Step" and i in (1, 3):
                accent = (leaf+("2" if i == 1 else "5"), 0, -1 if i == 1 else 0, -6)
            if accent:
                path, offset, pitch, gain = accent
                second = np.pad(layer(path, pitch, gain), (round(offset*48000), 0))
                size = max(len(second), len(main))
                main = np.pad(main, (0, size-len(main))) + np.pad(second, (0, size-len(second)))
            # Short low-pass before decimation to 24 kHz.
            taps = np.sinc(.45 * np.arange(-24, 25)) * np.hanning(49)
            pcm = np.convolve(main, taps / taps.sum(), mode="same")[::2]
            pcm *= min(.14, .89 / np.max(np.abs(pcm)))
            file = AUDIO / f"{event.lower()}-{i}.wav"
            with wave.open(str(file), "wb") as stream:
                stream.setparams((1, 2, 24000, 0, "NONE", "not compressed"))
                stream.writeframes(np.rint(pcm * 32767).astype("<i2").tobytes())
            hashes.append(hashlib.sha256(file.read_bytes()).hexdigest())
        result[event.lower()] = hashes
    (AUDIO / "samples.json").write_text(json.dumps(result), encoding="utf8")


assert bpy.data.scenes.get("Mossy Zombie") and Path(bpy.data.filepath).name == "Zombies.blend"
OUT.mkdir(parents=True, exist_ok=True)
AUDIO.mkdir(parents=True, exist_ok=True)
skins = [export_skin(name) for name in NAMES]
(OUT / "skins-v1.json").write_text(json.dumps(skins), encoding="utf8")
export_audio()
