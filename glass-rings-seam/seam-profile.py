import sys, math
import numpy as np
from PIL import Image

SCALE = 3.0
# Band radii as fractions of the outer radius, calibrated from the band-edge dips of a 1170 px capture.
BANDS = {"protein": (0.858, 1.0), "carbs": (0.716, 0.856), "fat": (0.572, 0.714)}

def lum(img):
    a = np.asarray(img.convert("RGB"), dtype=np.float64)
    return 0.2126*a[...,0] + 0.7152*a[...,1] + 0.0722*a[...,2]

def sample(L, x, y):
    x0, y0 = int(math.floor(x)), int(math.floor(y)); fx, fy = x-x0, y-y0
    return (L[y0,x0]*(1-fx)*(1-fy) + L[y0,x0+1]*fx*(1-fy) + L[y0+1,x0]*(1-fx)*fy + L[y0+1,x0+1]*fx*fy)

def geometry(img):
    # Same device and layout in every capture; calibrated once from the dark Today capture (widest chord and top edge).
    return 584.5, 762.5, 435.5

def ray(L, cx, cy, r0, r1, deg):
    t = math.radians(deg); dx, dy = math.sin(t), -math.cos(t)
    rs = np.arange(r0, r1 + 0.001, 1.0)
    return rs, np.array([sample(L, cx + r*dx, cy + r*dy) for r in rs])

def classify(L, cx, cy, lo, hi):
    mid = (lo + hi)/2
    series = np.array([ray(L, cx, cy, mid, mid, a)[1][0] for a in range(360)])
    if series.max() - series.min() < 25: return {a: "fill" for a in range(360)}
    thr = (np.percentile(series, 5) + np.percentile(series, 95))/2
    fill_high = series[5] > thr
    return {a: ("fill" if (series[a] > thr) == fill_high else "track") for a in range(360)}

def pick(cls, kind, n=3):
    good = [a for a in range(14, 346) if all(cls[(a+d) % 360] == kind for d in range(-12, 13))]
    if not good: return []
    return [good[int(i*(len(good)-1)/max(n-1, 1))] for i in range(n)] if len(good) >= n else good[:1]

def main(path, dump=False):
    img = Image.open(path); L = lum(img)
    cx, cy, rout = geometry(img)
    worst = 0; cworst = 0; rows = []
    for name, (f0, f1) in BANDS.items():
        lo, hi = f0*rout, f1*rout; lw = hi - lo
        cls = classify(L, cx, cy, lo, hi)
        for kind in ("track", "fill"):
            for ang in pick(cls, kind):
                rs, p = ray(L, cx, cy, lo - 3, hi + 3, ang)
                inside = [i for i, r in enumerate(rs) if lo + 2 <= r <= hi - 2]
                jumps = [(abs(p[i+1]-p[i]), i) for i in inside[:-1]]
                mj, mi = max(jumps); rel = (rs[mi] + 0.5 - lo)/lw
                cj = max(abs(p[i+1]-p[i]) for i in inside[:-1] if 0.40 <= (rs[i] + 0.5 - lo)/lw <= 0.60)
                rows.append((name, kind, ang, mj, rel, cj)); worst = max(worst, mj); cworst = max(cworst, cj)
                if dump and ang == pick(cls, kind)[0]:
                    print(f"  {name} {kind} {ang}deg: " + " ".join(f"{p[i]:.0f}" for i in inside))
    for r in rows: print(f"{r[0]:8s}{r[1]:6s} {r[2]:3d}deg max jump {r[3]:5.1f} at {r[4]:.2f} of band; centre 40-60% max jump {r[5]:5.1f}")
    print(f"WORST centre-zone jump {cworst:.1f}")
    print(f"WORST max adjacent-pixel jump inside band: {worst:.1f}  (centre=({cx:.1f},{cy:.1f}) rout={rout:.1f}px)")

if __name__ == "__main__":
    main(sys.argv[1], dump="--dump" in sys.argv)
