"""Extract separated artwork. Ambiguous cuts require explicit review."""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image, ImageOps, ImageDraw
from scipy import ndimage as nd

NAMES = {
    "avatar": ["avatar"] * 10,
    "villains": "majin-vegeta shisui madara itachi shadow majin-vegeta sasuke madara itachi sasuke".split(),
}


def isolate(tile):
    rgba = np.array(tile)
    rgb = rgba[:, :, :3].astype(float)
    alpha = rgba[:, :, 3]
    rim = np.zeros(alpha.shape, bool)
    rim[[0, -1]] = True
    rim[:, [0, -1]] = True
    # Preserve existing transparency. Only flood matte-like pixels from outside.
    if np.mean(alpha[rim] < 20) < .1:
        matte = np.median(rgb[rim], axis=0)
        distance = np.max(abs(rgb - matte), axis=2)
        candidate = (distance < 46) | (alpha < 10)
        outside = nd.binary_propagation(rim & candidate, mask=candidate)
        coverage = np.clip((distance - 16) / 30, 0, 1)
        alpha[outside] = np.minimum(alpha[outside], coverage[outside] * 255)
    alpha[alpha < 12] = 0
    labels, count = nd.label(alpha > 25, np.ones((3, 3)))
    sizes = np.bincount(labels.ravel(), minlength=count+1)
    keep = sizes >= max(5, alpha.size * .00012)
    keep[0] = False
    alpha[~nd.binary_dilation(keep[labels])] = 0
    art = Image.fromarray(rgba)
    bounds = art.getbbox()
    if not bounds:
        raise ValueError("blank tile")
    cut = np.any(alpha[rim] > 100)
    return art.crop(bounds), cut


def grid_edges(im, n, axis):
    # Detect a thin, consistent divider near each nominal seam.
    data = np.asarray(im).astype(float)
    if axis:
        data = data.transpose(1, 0, 2)
    length = data.shape[1]
    edges = []
    for i in range(n+1):
        x = round(i*length/n)
        lines = []
        for j in range(max(0,x-4), min(length,x+5)):
            strip = data[:, j]
            median = np.median(strip, axis=0)
            if median[3]<200 or np.ptp(median[:3])>20:
                continue
            if np.mean(np.max(abs(strip-median), axis=1)<12) < .75:
                continue
            neighbors = data[:, [max(0,j-4),min(length-1,j+4)], :3]
            contrast = abs(neighbors.mean(axis=2)-median[:3].mean())
            if np.mean(contrast.max(axis=1)>16)>.75:
                lines.append(j)
        # Keep the strongest contiguous line group nearest the seam.
        if lines:
            center = min(lines,key=lambda j:abs(j-x))
            lines = [j for j in lines if abs(center-j)<=2]
        edges.append((min(lines),max(lines)+1) if lines else (x,x))
    return edges


def clear_gutters(im, edges, top, bottom):
    """Center each cut on a nearby clear vertical gap, independently per row."""
    a = np.asarray(im.getchannel("A"))[top:bottom]
    radius = im.width // (len(edges)-1) // 7
    out = edges.copy()
    for i,(left,right) in enumerate(edges[1:-1],1):
        if left!=right or radius<3:
            continue
        start=left-radius
        clear=(a[:,start:right+radius].max(axis=0)<12)
        gaps=nd.find_objects(nd.label(clear)[0])
        if gaps:
            gap=max((g[0] for g in gaps),key=lambda g:g.stop-g.start)
            if gap.stop-gap.start>=4:
                x=start+(gap.start+gap.stop)//2
                out[i]=(x,x)
    return out


def silhouettes(im, columns, rows):
    """Keep connected silhouettes intact even where bounding boxes overlap."""
    rgba = np.asarray(im)
    labels, _ = nd.label(rgba[:,:,3] >= 12, np.ones((3,3)))
    sizes = np.bincount(labels.ravel())
    cells = [[] for _ in range(rows*columns)]
    for index, (ys,xs) in enumerate(nd.find_objects(labels),1):
        if sizes[index] < 15:
            continue
        x = (xs.start+xs.stop)*columns//(2*im.width)
        y = (ys.start+ys.stop)*rows//(2*im.height)
        cells[y*columns+x].append(index)
    for i,indices in enumerate(cells):
        if sum(sizes[k] > im.width*im.height/(columns*rows)*.12 for k in indices)!=1:
            raise SystemExit(f"Review silhouette separation in cell {i+1}")
        mask = np.isin(labels,indices)
        edge = any(side.any() for side in (mask[0],mask[-1],mask[:,0],mask[:,-1]))
        ys,xs = nd.find_objects(mask, max_label=1)[0]
        data = rgba[ys,xs].copy()
        data[~mask[ys,xs]] = 0
        yield Image.fromarray(data), edge


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sheet", type=Path)
    parser.add_argument("collection")
    parser.add_argument("--columns",type=int,default=5)
    parser.add_argument("--rows",type=int,default=2)
    parser.add_argument("--silhouettes",action="store_true",help="Use separate connected shapes on transparent sheets")
    parser.add_argument("--accept-edges",action="store_true")
    args = parser.parse_args()
    name = args.collection
    if not name.replace("-","").replace("_","").isalnum() or min(args.rows,args.columns)<1:
        parser.error("Use a simple folder name and positive dimensions")
    im = ImageOps.exif_transpose(Image.open(args.sheet)).convert("RGBA")
    if args.silhouettes:
        parts = silhouettes(im,args.columns,args.rows)
    else:
        xs,ys = grid_edges(im,args.columns,0),grid_edges(im,args.rows,1)
        cuts=[clear_gutters(im,xs,ys[j][1],ys[j+1][0]) for j in range(args.rows)]
    preview = Image.new("RGB",(args.columns*220,args.rows*220),"#e8e2d2")
    draw = ImageDraw.Draw(preview)
    flagged, result = [], {}
    for i in range(args.rows*args.columns):
        y,x = divmod(i,args.columns)
        try:
            if args.silhouettes:
                art,cut = next(parts)
            else:
                bounds = cuts[y][x][1],ys[y][1],cuts[y][x+1][0],ys[y+1][0]
                art,cut = isolate(im.crop(bounds))
        except ValueError as exc:
            raise SystemExit(f"Cell {i+1}: {exc}")
        art = ImageOps.contain(art,(248,248),Image.Resampling.LANCZOS)
        # Trim faint resampling halos before fixing the common baseline.
        art = art.crop(art.getchannel("A").point(lambda a: 255 if a>=12 else 0).getbbox())
        canvas = Image.new("RGBA",(256,256))
        canvas.paste(art,((256-art.width)//2,254-art.height))
        labels = NAMES.get(name,[])
        stem = labels[i] if i<len(labels) else f"{name}-{i+1:02}"
        result[f"{stem}--{i+1:02}.png"] = canvas
        # Reference books are 200 px tall. The maximum slot is 80% of that.
        left, floor = 220*x, 220*y+207
        draw.rectangle((left,floor,left+219,floor+12),fill="#704936")
        draw.line((left,floor,left+219,floor),fill="#bc9268",width=3)
        for dx,height,color in [(1,184,"#47615e"),(23,200,"#903e2d"),(196,176,"#48566b")]:
            bx=left+dx
            draw.rounded_rectangle((bx,floor-height,bx+20,floor-1),3,fill=color)
            for offset in (10,14,height-18,height-14):
                draw.line((bx+1,floor-offset,bx+19,floor-offset),fill="#dabb86")
        thumb = canvas.resize((160,160),Image.Resampling.LANCZOS)
        preview.paste(thumb,(left+40,floor-159),thumb)
        if cut:
            flagged.append(i+1)
            draw.rectangle((left,floor-205,left+219,floor+10),outline="red",width=2)
    Path("previews").mkdir(exist_ok=True)
    preview.save(f"previews/{name}.png")
    if flagged:
        print("Artwork touches a boundary, inspect red cells:",flagged)
        if not args.accept_edges:
            raise SystemExit("No assets written. Correct seams or review before --accept-edges")
    dest = Path("collections")/name
    dest.mkdir(parents=True,exist_ok=True)
    for file,canvas in result.items():
        canvas.save(dest/file)


if __name__=="__main__":
    main()
