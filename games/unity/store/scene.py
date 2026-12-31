"""One description of the demo scene. Writes the Unity scene and materials, and scene.json for the picture preview.

Run from games/unity: python3 store/scene.py [scene.json]
"""
import hashlib, json, math, sys
from pathlib import Path

BASE = Path(__file__).resolve().parent.parent
DEMO = BASE/'Assets/KantiTiny/Demo'
MESH = {'cube': 10202, 'cylinder': 10206, 'sphere': 10207, 'capsule': 10208}

# name: light side, dark side, rim
MATERIALS = {
    'Pip':    ('#FF9F43', '#E0662B', .22),
    'Belly':  ('#FFD59A', '#F2A75C', .10),
    'Ink':    ('#1B2033', '#0C0F1B', .10),
    'White':  ('#FFFFFF', '#B9C6E4', .10),
    'Mouth':  ('#6B1F2E', '#4A1220', .00),
    'Tongue': ('#FF7A86', '#E85A6B', .05),
    'Cheek':  ('#FF8264', '#F06A4A', .00),
    'Navy':   ('#2C3F77', '#1A2650', .25),
    'Green':  ('#34D399', '#169A6D', .30),
    'Sand':   ('#FFE0A6', '#C98F5A', .12),
    'Sea':    ('#1C7C93', '#135A74', 0),
    'Red':    ('#FF5D5D', '#B9334A', .12),
    'Lamp':   ('#FFF3B0', '#FFD84D', .50),
    'Star':   ('#DCE6FF', '#DCE6FF', .00),
}
SKY = '#16213F'
CAMERA = dict(pos=(0, 2.1, -10.8), euler=(12, 0, 0), fov=34)

# name, parent, mesh, position, rotation, scale, material (positions are local to the parent)
P = []
def part(name, parent, mesh, pos, rot=(0, 0, 0), scale=(1, 1, 1), mat=None): P.append((name, parent, mesh, pos, rot, scale, mat))

part('Island', None, None, (0, 0, 0))
part('Sea', 'Island', 'cylinder', (0, -1.75, 14), scale=(90, .1, 60), mat='Sea')
part('Sand', 'Island', 'sphere', (0, -1.75, .3), scale=(8.4, 1.5, 4.6), mat='Sand')
part('Rock', 'Island', 'sphere', (-2.9, -1.15, -.1), (0, 20, 12), (.9, .6, .7), 'Navy')
part('Small Rock', 'Island', 'sphere', (-2.2, -1.15, -.6), (0, 0, 0), (.42, .3, .4), 'Navy')

part('Lighthouse', None, None, (3.0, -1.2, 1.6))
part('Tower Base', 'Lighthouse', 'cylinder', (0, .55, 0), scale=(1.25, .55, 1.25), mat='White')
part('Band Low', 'Lighthouse', 'cylinder', (0, 1.45, 0), scale=(1.12, .35, 1.12), mat='Red')
part('Tower Middle', 'Lighthouse', 'cylinder', (0, 2.1, 0), scale=(1.0, .35, 1.0), mat='White')
part('Band High', 'Lighthouse', 'cylinder', (0, 2.75, 0), scale=(.9, .32, .9), mat='Red')
part('Balcony', 'Lighthouse', 'cylinder', (0, 3.12, 0), scale=(1.25, .06, 1.25), mat='Navy')
part('Lamp', 'Lighthouse', 'sphere', (0, 3.45, 0), scale=(.68, .72, .68), mat='Lamp')
part('Roof', 'Lighthouse', 'sphere', (0, 3.78, 0), scale=(.95, .42, .95), mat='Navy')
part('Knob', 'Lighthouse', 'sphere', (0, 4.03, 0), scale=(.16, .16, .16), mat='Green')

part('Pip', None, None, (0, -1.05, 0))
part('Body', 'Pip', None, (0, 0, 0))
part('Torso', 'Body', 'sphere', (0, 1.25, 0), scale=(2.5, 2.4, 2.2), mat='Pip')
part('Belly', 'Body', 'sphere', (0, .62, -.42), scale=(1.6, 1.1, 1.4), mat='Belly')
for side, x in (('Left', -1), ('Right', 1)):
    part(side+' Eye', 'Body', 'sphere', (x*.46, 1.66, -.93), (0, 0, 0), (.44, .52, .22), 'White')
    part(side+' Pupil', side+' Eye', 'sphere', (-x*.08, -.02, -.36), scale=(.52, .54, .5), mat='Ink')
    part(side+' Glint', side+' Eye', 'sphere', (-x*.08+.1, .12, -.62), scale=(.16, .15, .2), mat='White')
    part(side+' Cheek', 'Body', 'sphere', (x*.84, 1.3, -.78), (0, -x*40, 0), (.36, .24, .16), 'Cheek')
    part(side+' Arm', 'Pip', None, (x*1.12, 1.25, -.1), (0, 0, 0))
    part(side+' Hand', side+' Arm', 'capsule', (x*.16, -.36, -.05), (0, 0, x*20), (.36, .42, .36), 'Pip')
    part(side+' Foot', 'Pip', 'sphere', (x*.55, .02, -.35), scale=(.75, .34, 1.0), mat='Pip')
part('Mouth', 'Body', 'sphere', (0, 1.16, -1.055), (-8, 0, 0), (.46, .07, .2), 'Mouth')
part('Tongue', 'Mouth', 'sphere', (0, -.24, -.24), scale=(.6, .42, .6), mat='Tongue')
part('Hat', 'Body', None, (.12, 2.3, 0), (-6, 0, -9))
part('Hat Band', 'Hat', 'cylinder', (0, .06, 0), scale=(1.36, .13, 1.36), mat='Navy')
part('Hat Top', 'Hat', 'sphere', (0, .3, .02), scale=(1.72, .52, 1.72), mat='White')
part('Hat Brim', 'Hat', 'sphere', (0, -.02, -.52), (14, 0, 0), (1.2, .1, .8), 'Ink')
part('Hat Badge', 'Hat', 'sphere', (0, .13, -.68), scale=(.22, .22, .12), mat='Green')

part('Stars', None, None, (0, 0, 0))
for i, (x, y, s) in enumerate([(-13.5, 4.3, .10), (-5.4, 4.5, .13), (-10.6, 2.2, .08), (-3.6, 2.6, .08), (-1.6, 4.4, .09), (2.6, 3.9, .10),
                               (9.6, 4.2, .13), (11.8, 2.4, .08), (13.8, 4.4, .10), (4.4, 2.2, .07), (-12.6, .9, .07), (8.8, 1.6, .07)]):
    part(f'Star {i+1}', 'Stars', 'sphere', (x, y, 18), scale=(s*1.6,)*3, mat='Star')
part('Moon', 'Stars', 'sphere', (-7.9, 3.4, 19), scale=(1.9,)*3, mat='Lamp')

def quat(e):
    """Unity order: z, then x, then y."""
    x, y, z = (math.radians(a)/2 for a in e)
    def q(axis, a): v = [0, 0, 0, math.cos(a)]; v[axis] = math.sin(a); return v
    def mul(a, b):
        ax, ay, az, aw = a; bx, by, bz, bw = b
        return [aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz]
    return mul(mul(q(1, y), q(0, x)), q(2, z))

def guid(path): return hashlib.sha256(('Assets/KantiTiny/'+path).encode()).hexdigest()[:32]
def meta_guid(path):
    m = BASE/'Assets/KantiTiny'/(path+'.meta')
    if m.exists(): return next(l.split()[1] for l in m.read_text().splitlines() if l.startswith('guid:'))
    return guid(path)
def write_meta(path, body):
    (BASE/'Assets/KantiTiny'/(path+'.meta')).write_text(f'fileFormatVersion: 2\nguid: {guid(path)}\n{body}  externalObjects: {{}}\n  userData: \n  assetBundleName: \n  assetBundleVariant: \n')
def rgb(h): return [int(h[i:i+2], 16)/255 for i in (1, 3, 5)]
def color(h): r, g, b = rgb(h); return f'{{r: {r:.4f}, g: {g:.4f}, b: {b:.4f}, a: 1}}'
def vec(v, names='xyz'): return '{'+', '.join(f'{n}: {round(a, 6):g}' for n, a in zip(names, v))+'}'

def materials():
    write_meta('Demo/Shaders/DemoToon.shader', 'ShaderImporter:\n')
    for name, (light, dark, rim) in MATERIALS.items():
        (DEMO/f'Materials/{name}.mat').write_text(f'''%YAML 1.1
%TAG !u! tag:unity3d.com,2011:
--- !u!21 &2100000
Material:
  serializedVersion: 8
  m_ObjectHideFlags: 0
  m_CorrespondingSourceObject: {{fileID: 0}}
  m_PrefabInstance: {{fileID: 0}}
  m_PrefabAsset: {{fileID: 0}}
  m_Name: {name}
  m_Shader: {{fileID: 4800000, guid: {guid('Demo/Shaders/DemoToon.shader')}, type: 3}}
  m_Parent: {{fileID: 0}}
  m_ModifiedSerializedProperties: 0
  m_ValidKeywords: []
  m_InvalidKeywords: []
  m_LightmapFlags: 4
  m_EnableInstancingVariants: 0
  m_DoubleSidedGI: 0
  m_CustomRenderQueue: -1
  stringTagMap: {{}}
  disabledShaderPasses: []
  m_LockedProperties: 
  m_SavedProperties:
    serializedVersion: 3
    m_TexEnvs: []
    m_Ints: []
    m_Floats:
    - _Rim: {rim:g}
    m_Colors:
    - _Color: {color(light)}
    - _Shade: {color(dark)}
  m_BuildTextureStacks: []
  m_AllowLocking: 1
''')
        write_meta(f'Demo/Materials/{name}.mat', 'NativeFormatImporter:\n  mainObjectFileID: 2100000\n')

def scene():
    ids = {name: 100000+i*100 for i, (name, *_) in enumerate(P)}
    assert len(ids) == len(P), 'names must be unique'
    kids = {}
    for name, parent, *_ in P: kids.setdefault(parent, []).append(name)
    out, order = [], {None: 0}
    def block(kind, fid, title, body): out.append(f'--- !u!{kind} &{fid}\n{title}:\n  m_ObjectHideFlags: 0\n{body}')
    def game_object(fid, name, comps, tag='Untagged'):
        block(1, fid, 'GameObject', '  serializedVersion: 6\n  m_Component:\n'+''.join(f'  - component: {{fileID: {c}}}\n' for c in comps)
              + f'  m_Layer: 0\n  m_Name: {name}\n  m_TagString: {tag}\n  m_Icon: {{fileID: 0}}\n  m_NavMeshLayer: 0\n  m_StaticEditorFlags: 0\n  m_IsActive: 1\n')
    def transform(go, fid, pos, euler, scale, children, father):
        block(4, fid, 'Transform', f'  m_GameObject: {{fileID: {go}}}\n  serializedVersion: 2\n  m_LocalRotation: {vec(quat(euler), "xyzw")}\n  m_LocalPosition: {vec(pos)}\n  m_LocalScale: {vec(scale)}\n  m_ConstrainProportionsScale: 0\n'
              + ('  m_Children:\n'+''.join(f'  - {{fileID: {c}}}\n' for c in children) if children else '  m_Children: []\n')
              + f'  m_Father: {{fileID: {father}}}\n  m_LocalEulerAnglesHint: {vec(euler)}\n')
    def script(go, fid, path, fields):
        block(114, fid, 'MonoBehaviour', f'  m_GameObject: {{fileID: {go}}}\n  m_Enabled: 1\n  m_EditorHideFlags: 0\n  m_Script: {{fileID: 11500000, guid: {meta_guid(path)}, type: 3}}\n  m_Name: \n  m_EditorClassIdentifier: \n{fields}')
    T = lambda n: ids[n]+1
    VOICE = ids['Pip']+5
    for name, parent, mesh, pos, euler, scale, mat in P:
        go = ids[name]; comps = [go+1]
        if mesh: comps += [go+2, go+3]
        if name == 'Pip': comps += [go+4, go+5, go+6]
        if name == 'Mouth': comps += [go+4]
        game_object(go, name, comps)
        transform(go, go+1, pos, euler, scale, [T(k) for k in kids.get(name, [])], T(parent) if parent else 0)
        if mesh:
            block(33, go+2, 'MeshFilter', f'  m_GameObject: {{fileID: {go}}}\n  m_Mesh: {{fileID: {MESH[mesh]}, guid: 0000000000000000e000000000000000, type: 0}}\n')
            block(23, go+3, 'MeshRenderer', f'  m_GameObject: {{fileID: {go}}}\n  m_Enabled: 1\n  m_CastShadows: 0\n  m_ReceiveShadows: 0\n  m_LightProbeUsage: 0\n  m_ReflectionProbeUsage: 0\n  m_Materials:\n  - {{fileID: 2100000, guid: {guid(f"Demo/Materials/{mat}.mat")}, type: 2}}\n')
        if name == 'Pip':
            block(82, go+4, 'AudioSource', f'  m_GameObject: {{fileID: {go}}}\n  m_Enabled: 1\n  serializedVersion: 4\n  m_audioClip: {{fileID: 0}}\n  m_PlayOnAwake: 0\n  m_Volume: 1\n  m_Pitch: 1\n  Loop: 0\n  Mute: 0\n  Spatialize: 0\n  Priority: 128\n')
            script(go, go+5, 'Runtime/KantiSay.cs', '  loudness:\n    m_PersistentCalls:\n      m_Calls: []\n')
            script(go, go+6, 'Demo/Scripts/TalkingCharacter.cs', f'  voice: {{fileID: {VOICE}}}\n  body: {{fileID: {T("Body")}}}\n  leftArm: {{fileID: {T("Left Arm")}}}\n  rightArm: {{fileID: {T("Right Arm")}}}\n  eyes:\n  - {{fileID: {T("Left Eye")}}}\n  - {{fileID: {T("Right Eye")}}}\n')
        if name == 'Mouth':
            script(go, go+4, 'Runtime/KantiMouth.cs', f'  voice: {{fileID: {VOICE}}}\n  openScale: {vec(OPEN)}\n  speed: 28\n')
    game_object(9000, 'Main Camera', [9001, 9002, 9003], 'MainCamera')
    transform(9000, 9001, CAMERA['pos'], CAMERA['euler'], (1, 1, 1), [], 0)
    sky = color(SKY)
    block(20, 9002, 'Camera', f'''  m_GameObject: {{fileID: 9000}}
  m_Enabled: 1
  serializedVersion: 2
  m_ClearFlags: 2
  m_BackGroundColor: {sky}
  m_projectionMatrixMode: 1
  m_NormalizedViewPortRect:
    serializedVersion: 2
    x: 0
    y: 0
    width: 1
    height: 1
  near clip plane: 0.3
  far clip plane: 200
  field of view: {CAMERA['fov']}
  orthographic: 0
  orthographic size: 5
  m_Depth: -1
  m_CullingMask:
    serializedVersion: 2
    m_Bits: 4294967295
  m_RenderingPath: -1
  m_TargetTexture: {{fileID: 0}}
  m_TargetDisplay: 0
  m_HDR: 0
  m_AllowMSAA: 1
''')
    block(81, 9003, 'AudioListener', '  m_GameObject: {fileID: 9000}\n  m_Enabled: 1\n')
    game_object(9100, 'Controls', [9101, 9102])
    transform(9100, 9101, (0, 0, 0), (0, 0, 0), (1, 1, 1), [], 0)
    lines = ['Welcome back, captain.', 'The bridge is out. Take the ferry at 7:30.', 'You found 3 gold keys!', 'Who goes there?']
    script(9100, 9102, 'Demo/Scripts/DemoControls.cs', f'  voice: {{fileID: {VOICE}}}\n  typed: Type a line and I will say it.\n  readyLines:\n'+''.join(f"  - '{l}'\n" for l in lines))
    roots = [9001, 9101]+[T(n) for n in kids[None]]
    out.append('--- !u!1660057539 &9223372036854775807\nSceneRoots:\n  m_ObjectHideFlags: 0\n  m_Roots:\n'+''.join(f'  - {{fileID: {r}}}\n' for r in roots))
    (DEMO/'KantiTinyDemo.unity').write_text('%YAML 1.1\n%TAG !u! tag:unity3d.com,2011:\n'+''.join(out))
    write_meta('Demo/KantiTinyDemo.unity', 'DefaultImporter:\n')

OPEN = (.62, .52, .2)
if __name__ == '__main__':
    (DEMO/'Materials').mkdir(parents=True, exist_ok=True)
    materials(); scene()
    print(len(P), 'objects,', len(MATERIALS), 'materials')
    if len(sys.argv) > 1:
        json.dump(dict(materials=MATERIALS, sky=SKY, camera=dict(CAMERA, quat=quat(CAMERA['euler'])), open=OPEN,
                       parts=[dict(name=n, parent=p, mesh=m, pos=o, quat=quat(r), scale=s, mat=t) for n, p, m, o, r, s, t in P]), open(sys.argv[1], 'w'))
