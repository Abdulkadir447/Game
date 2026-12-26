"""Render preview PNGs of GLB meshes using matplotlib (no GL needed).
Reads GLB binary directly, extracts positions/indices, renders 3-view wireframe.
"""
import json, struct, os, sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

def parse_glb(path):
    """Parse a GLB file and extract mesh positions and indices."""
    with open(path, 'rb') as f:
        data = f.read()

    magic, version, length = struct.unpack('<III', data[:12])
    if magic != 0x46546C67:
        raise ValueError(f"Not a GLB file: {path}")

    pos = None
    normals = None
    faces = None
    gltf_json = None
    buffer_data = None

    idx = 12
    while idx < len(data):
        chunk_len, chunk_type = struct.unpack('<II', data[idx:idx+8])
        chunk_data = data[idx+8:idx+8+chunk_len]
        if chunk_type == 0x4E4F534A:  # JSON chunk
            gltf_json = json.loads(chunk_data)
        elif chunk_type == 0x004E4942:  # BIN chunk
            buffer_data = chunk_data
        idx += 8 + chunk_len

    if gltf_json is None or buffer_data is None:
        return None, None, None

    accessors = gltf_json.get('accessors', [])
    bufferviews = gltf_json.get('bufferViews', [])
    meshes = gltf_json.get('meshes', [])

    for mesh in meshes:
        for prim in mesh.get('primitives', []):
            attrs = prim.get('attributes', {})
            idx_accessor = prim.get('indices')
            if 'POSITION' in attrs:
                pos_acc = accessors[attrs['POSITION']]
                pos_bv = bufferviews[pos_acc['bufferView']]
                byte_offset = pos_bv.get('byteOffset', 0)
                comp_type = pos_acc['componentType']
                count = pos_acc['count']
                if comp_type == 5126:
                    fmt = '<f'
                    nbytes = 4
                elif comp_type == 5125:
                    fmt = '<I'
                    nbytes = 4
                elif comp_type == 5123:
                    fmt = '<H'
                    nbytes = 2
                else:
                    fmt = '<f'
                    nbytes = 4
                type_size = pos_acc['type']
                if type_size == 'VEC3':
                    n = 3
                elif type_size == 'VEC2':
                    n = 2
                else:
                    n = 1
                raw = buffer_data[byte_offset:byte_offset + count * n * nbytes]
                pos = np.frombuffer(raw, dtype=fmt).reshape(count, n)
            if 'NORMAL' in attrs:
                norm_acc = accessors[attrs['NORMAL']]
                norm_bv = bufferviews[norm_acc['bufferView']]
                byte_offset = norm_bv.get('byteOffset', 0)
                count = norm_acc['count']
                raw = buffer_data[byte_offset:byte_offset + count * 3 * 4]
                normals = np.frombuffer(raw, dtype='<f').reshape(count, 3)
            if idx_accessor is not None:
                idx_acc = accessors[idx_accessor]
                idx_bv = bufferviews[idx_acc['bufferView']]
                byte_offset = idx_bv.get('byteOffset', 0)
                comp_type = idx_acc['componentType']
                count = idx_acc['count']
                if comp_type == 5125:
                    fmt = '<I'
                elif comp_type == 5123:
                    fmt = '<H'
                else:
                    fmt = '<I'
                nbytes = 4 if comp_type == 5125 else 2
                raw = buffer_data[byte_offset:byte_offset + count * nbytes]
                faces = np.frombuffer(raw, dtype=fmt)
            break
        break
    return pos, normals, faces


def render_preview(glb_path, out_png, title):
    """Render a 3-view wireframe preview of a GLB mesh."""
    pos, normals, faces = parse_glb(glb_path)
    if pos is None:
        print(f"  FAIL: no positions in {glb_path}")
        return False

    if faces is not None:
        tris = faces.reshape(-1, 3)
    else:
        # No indices - use vertices as triangles (fallback)
        tris = np.arange(len(pos)).reshape(-1, 3)
        tris = tris[:len(pos)//3]

    # Center and scale
    center = pos.mean(axis=0)
    pos = pos - center
    radius = np.max(np.abs(pos))
    if radius > 0:
        scale = 1.5 / radius
        pos = pos * scale

    fig = plt.figure(figsize=(9, 3), dpi=150)
    fig.patch.set_facecolor('#1a1a2e')

    # 3 views: front (XZ), side (YZ), top (XY)
    views = [
        ('Front (XZ)', 'x', 'z'),
        ('Side (YZ)', 'y', 'z'),
        ('Top (XY)', 'x', 'y'),
    ]

    for i, (vlabel, ax1, ax2) in enumerate(views):
        ax = fig.add_subplot(1, 3, i+1, projection='3d')
        ax.set_facecolor('#1a1a2e')

        # Project triangles to 2D for wireframe
        for tri in tris[:2000]:  # limit for speed
            pts = pos[tri]
            pts_2d = pts[:, [0, 1, 2]]  # will select below
            # Select the two axes
            idx_map = {'x': 0, 'y': 1, 'z': 2}
            a1 = idx_map[ax1]
            a2 = idx_map[ax2]
            x = pts[:, a1]
            y = pts[:, a2]
            ax.plot([x[0], x[1], x[2], x[0]], [y[0], y[1], y[2], y[0]],
                    color='#4fc3f7', linewidth=0.3, alpha=0.7)

        ax.set_xlim(-1.5, 1.5)
        ax.set_ylim(-1.5, 1.5)
        ax.set_zlim(-1.5, 1.5)
        ax.set_xticks([])
        ax.set_yticks([])
        ax.set_zticks([])
        ax.set_xlabel('')
        ax.set_ylabel('')
        ax.set_zlabel('')
        ax.set_title(vlabel, color='white', fontsize=9)
        # Remove panes
        for axis in [ax.xaxis, ax.yaxis, ax.zaxis]:
            axis.pane.set_visible(False)
        ax.xaxis.pane.set_edgecolor('none')
        ax.yaxis.pane.set_edgecolor('none')
        ax.zaxis.pane.set_edgecolor('none')

    fig.suptitle(title, color='white', fontsize=10, y=0.98)
    plt.tight_layout(rect=[0, 0, 1, 0.95])
    fig.savefig(out_png, facecolor='#1a1a2e', bbox_inches='tight')
    plt.close(fig)
    print(f"  Rendered: {out_png}")
    return True


meshes = [
    ("human/human_base", "Human Base"),
    ("monsters/feline_quad", "Feline Quad"),
    ("monsters/horned_beast", "Horned Beast"),
    ("monsters/rat_humanoid", "Rat Humanoid"),
    ("monsters/crocodile", "Crocodile"),
    ("monsters/raven", "Raven"),
    ("monsters/demonic_brute", "Demonic Brute"),
    ("monsters/wolf", "Wolf"),
    ("monsters/bull", "Bull"),
    ("monsters/fox", "Fox"),
    ("monsters/skeleton_knight", "Skeleton Knight"),
    ("monsters/plague_doctor", "Plague Doctor"),
]

os.makedirs("/home/user/Game/ci-logs", exist_ok=True)
results = []
for name, title in meshes:
    glb = f"/home/user/Game/assets/meshes/{name}.glb"
    out = f"/home/user/Game/ci-logs/preview_{name.split('/')[-1].replace('_', '')}.png"
    print(f"Rendering {name}...")
    ok = render_preview(glb, out, title)
    results.append((name, ok))

print("\n=== RENDER RESULTS ===")
for name, ok in results:
    status = "OK" if ok else "FAIL"
    print(f"  {name}: {status}")
print(f"\n{sum(1 for _,ok in results if ok)}/{len(results)} rendered")
