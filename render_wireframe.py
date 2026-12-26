"""Render preview PNGs of GLB meshes using matplotlib (no GL needed).
Reads GLB binary directly, extracts positions/indices, renders a single
isometric shaded view with proper depth sorting (painter's algorithm).
"""
import json, struct, os
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import LightSource

def parse_glb(path):
    """Parse a GLB file and extract mesh positions, normals, and indices."""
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
        if chunk_type == 0x4E4F534A:
            gltf_json = json.loads(chunk_data)
        elif chunk_type == 0x004E4942:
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
                n = 3 if type_size == 'VEC3' else 2 if type_size == 'VEC2' else 1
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


def compute_face_normals(pos, faces):
    """Compute per-face normals via cross product."""
    v0 = pos[faces[:, 0]]
    v1 = pos[faces[:, 1]]
    v2 = pos[faces[:, 2]]
    edge1 = v1 - v0
    edge2 = v2 - v0
    normals = np.cross(edge1, edge2)
    lengths = np.linalg.norm(normals, axis=1, keepdims=True)
    lengths[lengths == 0] = 1.0
    return normals / lengths


def project_isometric(points):
    """Project 3D points to 2D using an isometric orthographic projection."""
    # Isometric: rotate 45° around Y, then ~35.26° (arctan(1/sqrt(2)) around X
    # Simple isometric matrix
    cos_a = np.cos(np.radians(45))
    sin_a = np.sin(np.radians(45))
    cos_b = np.cos(np.radians(35.264))
    sin_b = np.sin(np.radians(35.264))

    # Rotate around Y (vertical) by 45°
    x1 = points[:, 0] * cos_a + points[:, 2] * sin_a
    z1 = -points[:, 0] * sin_a + points[:, 2] * cos_a
    y1 = points[:, 1]

    # Rotate around X by 35.264° (tilt)
    y2 = y1 * cos_b - z1 * sin_b
    z2 = y1 * sin_b + z1 * cos_b

    # Orthographic projection: x = x1, y = z2 (screen y is inverted)
    return x1, -z2, z2  # return x, y, and depth (z2) for sorting


def render_preview(glb_path, out_png, title):
    """Render a single isometric shaded preview of a GLB mesh."""
    pos, normals, faces = parse_glb(glb_path)
    if pos is None:
        print(f"  FAIL: no positions in {glb_path}")
        return False

    if faces is not None:
        tris = faces.reshape(-1, 3)
    else:
        tris = np.arange(len(pos)).reshape(-1, 3)
        tris = tris[:len(pos)//3]

    # Center and scale
    center = pos.mean(axis=0)
    pos = pos - center
    radius = np.max(np.abs(pos))
    if radius > 0:
        scale = 1.5 / radius
        pos = pos * scale

    # Compute face normals if not available
    if normals is None:
        normals = compute_face_normals(pos, tris)

    # Get face positions and normals
    face_pos = pos[tris]  # (n_tris, 3, 3)
    face_normals = normals[tris]  # (n_tris, 3)

    # Project all vertices to 2D
    proj_x, proj_y, proj_depth = project_isometric(pos)

    # Light direction (from upper-left-front)
    light = np.array([0.5, 0.7, 0.5])
    light = light / np.linalg.norm(light)

    # Project face vertices to 2D
    face_proj_x = proj_x[tris]  # (n_tris, 3)
    face_proj_y = proj_y[tris]  # (n_tris, 3)

    # Compute shading per face (Lambertian)
    dot_products = np.clip(face_normals @ light, 0, 1)
    # Also add ambient
    shade = 0.3 + 0.7 * dot_products  # (n_tris,)

    # Base color: a nice blue-grey
    base_color = np.array([0.45, 0.65, 0.85])

    # Apply shading
    face_colors = base_color[np.newaxis, :] * shade[:, np.newaxis]  # (n_tris, 3)

    # Depth for painter's algorithm (sort back to front)
    face_depth = proj_depth[tris].mean(axis=1)
    sort_order = np.argsort(face_depth)  # ascending = back to front

    fig, ax = plt.subplots(figsize=(6, 6), dpi=150)
    fig.patch.set_facecolor('#1a1a2e')
    ax.set_facecolor('#1a1a2e')

    # Draw triangles back-to-front
    for i in sort_order:
        xs = face_proj_x[i]
        ys = face_proj_y[i]
        color = face_colors[i]
        ax.fill(xs, ys, color=color, linewidth=0, alpha=0.95)

    # Add subtle edge lines for definition
    for i in sort_order:
        xs = face_proj_x[i]
        ys = face_proj_y[i]
        ax.plot([xs[0], xs[1], xs[2], xs[0]], [ys[0], ys[1], ys[2], ys[0]],
                color='#1a1a2e', linewidth=0.15, alpha=0.3)

    ax.set_aspect('equal')
    ax.set_xlim(-2, 2)
    ax.set_ylim(-2, 2)
    ax.set_xticks([])
    ax.set_yticks([])
    ax.set_xlabel('')
    ax.set_ylabel('')
    ax.set_title(title, color='white', fontsize=12, pad=10)

    # Remove spines
    for spine in ax.spines.values():
        spine.set_visible(False)

    plt.tight_layout()
    fig.savefig(out_png, facecolor='#1a1a2e', bbox_inches='tight', pad_inches=0.2)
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

os.makedirs("/home/user/Game/assets/previews", exist_ok=True)
results = []
for name, title in meshes:
    glb = f"/home/user/Game/assets/meshes/{name}.glb"
    # Keep the same filename as before
    out_name = name.split('/')[-1].replace('_', '')
    out = f"/home/user/Game/assets/previews/preview_{out_name}.png"
    print(f"Rendering {name}...")
    ok = render_preview(glb, out, title)
    results.append((name, ok))

print("\n=== RENDER RESULTS ===")
for name, ok in results:
    status = "OK" if ok else "FAIL"
    print(f"  {name}: {status}")
print(f"\n{sum(1 for _,ok in results if ok)}/{len(results)} rendered")
