# Re-pixela los cuadros de un enemigo a la densidad del mundo (1 px de dibujo = 1 px de juego).
# Uso: repix.py <carpeta enemigo> <escala>. Escribe en <carpeta>/native/<anim>/ sin tocar los originales.
import sys, os, glob
from PIL import Image
base, s = sys.argv[1], float(sys.argv[2])
pal_src = None
files = [f for f in glob.glob(os.path.join(base, '*', '*.png')) if '/native/' not in f]
# Paleta común del enemigo (todas las animaciones), así los colores no cambian entre cuadros.
sheet = Image.new('RGB', (64 * 8, 64 * ((len(files) + 7) // 8)))
for i, f in enumerate(files):
    im = Image.open(f).convert('RGBA').resize((64, 64))
    sheet.paste(im.convert('RGB'), ((i % 8) * 64, (i // 8) * 64))
pal = sheet.quantize(48)
for f in files:
    im = Image.open(f).convert('RGBA')
    w, h = round(im.width * s), round(im.height * s)
    a = im.split()[3].resize((w, h), Image.BOX).point(lambda v: 255 if v > 110 else 0)
    small = im.resize((w, h), Image.LANCZOS)
    q = small.convert('RGB').quantize(palette=pal, dither=Image.Dither.NONE).convert('RGBA')
    q.putalpha(a)
    # Contorno oscuro de 1 px (como el dibujo original): los pixeles del borde se oscurecen.
    px = q.load()
    W, H = q.size
    edge = []
    for y in range(H):
        for x in range(W):
            if px[x, y][3] == 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= W or ny >= H or px[nx, ny][3] == 0:
                    edge.append((x, y)); break
    for x, y in edge:
        r, g, b, _ = px[x, y]
        if max(r, g, b) > 190:
            continue  # brillos y tajos (efectos) sin contorno
        px[x, y] = (int(r * 0.3), int(g * 0.3), int(b * 0.35), 255)
    anim = os.path.basename(os.path.dirname(f))
    out = os.path.join(base, 'native', anim)
    os.makedirs(out, exist_ok=True)
    q.save(os.path.join(out, os.path.basename(f)))
print(base, len(files), 'cuadros', w, 'x', h)
