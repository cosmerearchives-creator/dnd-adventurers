"""Takes the pictures out of the exported models and keeps one copy of each in game/models/tex, so they can
be imported as small lossy textures. A model's material is named after its picture; the game puts it back.
Run after any of the exports: python scripts/art3d_slim.py   (standard library only)"""
import glob, hashlib, json, os, struct

root = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'game', 'models')
tex = os.path.join(root, 'tex')
os.makedirs(tex, exist_ok=True)

for path in glob.glob(os.path.join(root, '*.glb')) + glob.glob(os.path.join(root, 'sprites', '*.glb')):
    data = open(path, 'rb').read()
    n = struct.unpack('<I', data[12:16])[0]
    doc = json.loads(data[20:20 + n])
    blob = data[28 + n:]
    views = doc['bufferViews']
    names, drop = [], set()
    for image in doc.get('images', []):
        view = views[image['bufferView']]
        start = view.get('byteOffset', 0)
        picture = blob[start:start + view['byteLength']]
        name = hashlib.sha1(picture).hexdigest()[:12]
        open(os.path.join(tex, name + ('.png' if image['mimeType'] == 'image/png' else '.jpg')), 'wb').write(picture)
        names.append(name)
        drop.add(image['bufferView'])
    for material in doc.get('materials', []):
        look = material.get('pbrMetallicRoughness', {})
        used = look.pop('baseColorTexture', None)
        if used:
            material['name'] = names[doc['textures'][used['index']]['source']]
        look['metallicFactor'] = 0.0  # left unsaid it means solid metal, which renders nearly black
        for extra in ('normalTexture', 'occlusionTexture', 'emissiveTexture'):
            material.pop(extra, None)
        look.pop('metallicRoughnessTexture', None)
    for key in ('images', 'textures', 'samplers'):
        doc.pop(key, None)
    # Rebuild the binary without the pictures.
    kept, moved, out = [], {}, b''
    for i, view in enumerate(views):
        if i in drop:
            continue
        start = view.get('byteOffset', 0)
        moved[i] = len(kept)
        kept.append(dict(view, byteOffset=len(out)))
        out += blob[start:start + view['byteLength']]
        out += b'\0' * (-len(out) % 4)
    for accessor in doc['accessors']:
        accessor['bufferView'] = moved[accessor['bufferView']]
    doc['bufferViews'] = kept
    doc['buffers'] = [{'byteLength': len(out)}]
    head = json.dumps(doc, separators=(',', ':')).encode()
    head += b' ' * (-len(head) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(head) + len(out)))
        f.write(struct.pack('<I4s', len(head), b'JSON') + head)
        f.write(struct.pack('<I4s', len(out), b'BIN\0') + out)
print(len(os.listdir(tex)), 'pictures')
