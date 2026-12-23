"""Bake inventory-only orthographic block renders; never writes source block textures.
Run with: uv run --with pillow python tools/render_inventory_icons.py
Pinecone has sixteen occupied texture imports and no static atlas UV selector.
The generated Lua draws merged, flat-color rectangles from the separate PNGs.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json,sys,hashlib
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'scripts/textures'
OUT=ROOT/'textures/inventory'
OUT.mkdir(parents=True,exist_ok=True)
N=20
# item ID, output name, top and side: match the current world texture bindings.
BLOCKS=[(1,'stone','block_stone','block_stone'),(2,'dirt','block_dirt','block_dirt'),(3,'sand','block_sand','block_sand'),(4,'gravel','block_gravel','block_gravel'),(5,'log','block_log_end','block_wood'),(6,'leaves','block_leaves','block_leaves'),(7,'planks','block_planks','block_planks'),(9,'crafting_table','block_crafting_table_top','block_crafting_table_side'),(13,'iron_ore','block_iron_ore','block_iron_ore')]
# Items that have a model: bake the same model the hand shows, tinted like the
# world does (wood warm, stone/iron neutral). item ID, icon name, model, tint.
MODELS=[(10,'wood_pickaxe','pickaxe',(0.62,0.45,0.28)),(14,'wood_axe','axe',(0.62,0.45,0.28)),
        (15,'wood_shovel','shovel',(0.62,0.45,0.28)),(16,'wood_sword','sword',(0.62,0.45,0.28)),
        (17,'stone_pickaxe','pickaxe',(0.62,0.645,0.67)),(18,'stone_axe','axe',(0.62,0.645,0.67)),
        (19,'stone_shovel','shovel',(0.62,0.645,0.67)),(20,'stone_sword','sword',(0.62,0.645,0.67)),
        (23,'iron_pickaxe','pickaxe',(0.62,0.645,0.67)),(24,'iron_axe','axe',(0.62,0.645,0.67)),
        (25,'iron_shovel','shovel',(0.62,0.645,0.67)),(26,'iron_sword','sword',(0.62,0.645,0.67)),
        (12,'torch','torch',(1,1,1)),(29,'door','door_x',(1,1,1)),
        (30,'fence','fence_x',(1,1,1)),(31,'gate','gate_x',(1,1,1))]

# Flat items with no model or block: 20 x 20 pixel art, '.' is empty.
MEAT=["....................","....................","....................","....................",
"........rrrrr.......","......rrRRRRrr......",".....rRRRpRRRRr.....","....rRRpppRRRRRr....",
"....rRRRpRRRRpRr....","...rRRRRRRRRpppRr...","...rRRpRRRRRRpRRr...","...rRppRRRRRRRRRr...",
"...rRRpRRRRRRRRr....","....rRRRRRpRRRRr....",".....rrRRRRRRRr.....",".......rrrrrrr......",
"....................","....................","....................","...................."]
ART={
 8:('stick',None,{'l':(201,148,92),'m':(150,101,56),'d':(96,62,32)}),
 11:('coal',["....................","....................","....................",".......kkkkkk.......",
".....kkkggkkkkk.....","....kkkgGGgkkkkk....","...kkkkkggkkkgkkk...","...kkkkkkkkkgGgkkk..",
"..kkkgkkkkkkkgkkkk..","..kkgGgkkkkkkkkkkk..","..kkkgkkkkkgkkkkkd..","..kkkkkkkkgGgkkkkd..",
"...kkkkkkkkgkkkkdd..","...dkkkgkkkkkkkdd...","....ddkkkkkkkddd....",".....ddddddddd......",
"....................","....................","....................","...................."],
  {'k':(42,42,46),'g':(78,78,84),'G':(128,128,136),'d':(20,20,22)}),
 21:('iron_ingot',["....................","....................","....................","....................",
"....................","....................","......hhhhhhhhhh....",".....hWWWWWWWWWhs...",
"....hWWWWWWWWWhss...","...hhhhhhhhhhhsss...","...gGGGGGGGGGgsss...","...gGGGGGGGGGgss....",
"...gggggggggggs.....","...dddddddddddd.....","....................","....................",
"....................","....................","....................","...................."],
  {'h':(236,238,240),'W':(212,215,218),'G':(174,179,184),'g':(138,144,150),'s':(108,114,120),'d':(77,82,87)}),
 27:('raw_meat',MEAT,{'R':(200,65,75),'r':(142,42,50),'p':(240,168,168)}),
 28:('cooked_meat',MEAT,{'R':(138,90,50),'r':(90,56,32),'p':(185,130,80)}),
 34:('wild_carrot',[
"....................","........Gg..gG......",".......gGGggGGg.....","......gGgGGgGgg.....",
".......gGGgGGg......","........ggggg.......","........oOOo........",".......oOOOo........",
"......oOOOo.........",".....oOOOo..........","....oOOOo...........","....oOOo............",
"...oOOo.............","...oOo..............","..oOOo..............","..oOo...............",
"..oo................",".od.................","....................","...................."],
  {'g':(62,132,51),'G':(112,178,71),'o':(228,124,42),'O':(255,172,72),'d':(156,76,22)}),
}
def draw_art(rows,pal):
 im=Image.new('RGBA',(N,N))
 if rows is None:
  for i in range(3,17):
   im.putpixel((i,19-i),pal['l']+(255,));im.putpixel((i+1,19-i),pal['m']+(255,));im.putpixel((i,20-i),pal['d']+(255,))
  return im
 for y,row in enumerate(rows):
  assert len(row)==N,(row,len(row))
  for x,ch in enumerate(row):
   if ch!='.':im.putpixel((x,y),pal[ch]+(255,))
 return im
# (origin, horizontal edge, vertical edge, face brightness). Orthographic cube.
FACES=[((2,7),(10,5),(0,11),0.77),((12,12),(10,-5),(0,11),0.58),((12,2),(10,5),(-10,5),1.0)]
def render(top,side):
 im=Image.new('RGBA',(N,N))
 for face,(o,a,b,light) in enumerate(FACES):
  o=tuple(v*N/24 for v in o);a=tuple(v*N/24 for v in a);b=tuple(v*N/24 for v in b)
  tx=Image.open(SRC/((top if face==2 else side)+'.png')).convert('RGBA')
  det=a[0]*b[1]-a[1]*b[0]
  for y in range(N):
   for x in range(N):
    dx=x+.5-o[0];dy=y+.5-o[1]
    u=(dx*b[1]-dy*b[0])/det;v=(a[0]*dy-a[1]*dx)/det
    if 0<=u<1 and 0<=v<1:
     r,g,bb,alpha=tx.getpixel((min(tx.width-1,int(u*tx.width)),min(tx.height-1,int(v*tx.height))))
     im.putpixel((x,y),(int(r*light),int(g*light),int(bb*light),alpha))
 return im

def rectangles(im):
 # Merge equal horizontal runs vertically, so drawing is bounded and batched.
 active={};done=[]
 for y in range(N):
  row={};x=0
  while x<N:
   c=im.getpixel((x,y));end=x+1
   while end<N and im.getpixel((end,y))==c:end+=1
   if c[3]:
    key=(x,end-x,c)
    old=active.pop(key,None)
    row[key]=(x,old[1] if old else y,end-x,(old[3]+1) if old else 1,c)
   x=end
  done.extend(active.values());active=row
 done.extend(active.values());return done

def render_model(path):
 """Orthographic z-buffer render of the actual GLB in its rest pose."""
 import struct,io,math
 raw=path.read_bytes();length=struct.unpack_from('<I',raw,12)[0]
 gltf=json.loads(raw[20:20+length]);binary=raw[28+length:]
 def accessor(index):
  a=gltf['accessors'][index];view=gltf['bufferViews'][a['bufferView']]
  kind={5126:'f',5123:'H',5125:'I',5121:'B'}[a['componentType']]
  count={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  fmt='<'+kind*count;step=view.get('byteStride',struct.calcsize(fmt))
  offset=view.get('byteOffset',0)+a.get('byteOffset',0)
  return [struct.unpack_from(fmt,binary,offset+i*step) for i in range(a['count'])]
 image=gltf['images'][0];view=gltf['bufferViews'][image['bufferView']]
 tex=Image.open(io.BytesIO(binary[view['byteOffset']:view['byteOffset']+view['byteLength']])).convert('RGBA')
 triangles=[];points=[]
 for mesh in gltf['meshes']:
  for primitive in mesh['primitives']:
   attrs=primitive['attributes'];verts=accessor(attrs['POSITION']);uvs=accessor(attrs['TEXCOORD_0']);normals=accessor(attrs['NORMAL']);indices=accessor(primitive['indices'])
   projected=[(.7071*(x-z),.866*y-.35355*(x+z),.6124*(x+z)+.5*y) for x,y,z in verts]
   points.extend(projected)
   for i in range(0,len(indices),3):
    ids=[indices[i+j][0] for j in range(3)]
    triangles.append(([projected[j] for j in ids],[uvs[j] for j in ids],normals[ids[0]]))
 lo=[min(p[j] for p in points) for j in range(2)];hi=[max(p[j] for p in points) for j in range(2)]
 scale=(N-3)/max(hi[j]-lo[j] for j in range(2));mid=[(hi[j]+lo[j])/2 for j in range(2)]
 im=Image.new('RGBA',(N,N));depth=[-1e6]*(N*N)
 for verts,uvs,normal in triangles:
  pts=[(N/2+(x-mid[0])*scale,N/2-(y-mid[1])*scale,z) for x,y,z in verts]
  a,b,c=pts;den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
  if abs(den)<1e-6:continue
  light=.55+.45*max(0,normal[1])+.22*max(0,normal[2])
  for y in range(max(0,int(min(p[1] for p in pts))),min(N,math.ceil(max(p[1] for p in pts)))):
   for x in range(max(0,int(min(p[0] for p in pts))),min(N,math.ceil(max(p[0] for p in pts)))):
    u=((b[1]-c[1])*(x+.5-c[0])+(c[0]-b[0])*(y+.5-c[1]))/den
    v=((c[1]-a[1])*(x+.5-c[0])+(a[0]-c[0])*(y+.5-c[1]))/den;w=1-u-v
    if min(u,v,w)<-1e-5:continue
    z=u*a[2]+v*b[2]+w*c[2]
    if z<=depth[y*N+x]:continue
    tx=sum(t*q[0] for t,q in zip((u,v,w),uvs));ty=sum(t*q[1] for t,q in zip((u,v,w),uvs))
    rgba=tex.getpixel((min(tex.width-1,max(0,int(tx*tex.width))),min(tex.height-1,max(0,int(ty*tex.height)))))
    if rgba[3]==0:continue
    im.putpixel((x,y),tuple(min(255,int(v*light)) for v in rgba[:3])+(rgba[3],));depth[y*N+x]=z
 return im

palette=[];results=[];manifest={}
for item,name,top,side in BLOCKS:
 im=render(top,side)
 # Keep the silhouette exact; restrict the baked palette, not the source texture.
 mask=im.getchannel('A');rgb=im.convert('RGB').quantize(colors=6,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGBA');rgb.putalpha(mask);im=rgb
 rects=rectangles(im)
 im.resize((32,32),Image.Resampling.NEAREST).save(OUT/(name+'.png'))
 data=[]
 for x,y,w,h,c in rects:
  if c not in palette:palette.append(c)
  data.extend([x,N-y-h,w,h,palette.index(c)+1])
 results.append((item,data));manifest[name]={'item':item,'rectangles':len(rects),'source_top':top+'.png','source_side':side+'.png'}
 print(name,len(rects))
# Items whose look is a model: bake that model, tinted like the held copy.
def tinted(im,t):
 if t==(1,1,1):return im
 out=im.copy();px=out.load()
 for y in range(N):
  for x in range(N):
   r,g,b,a=px[x,y]
   if a:px[x,y]=(min(255,int(r*t[0])),min(255,int(g*t[1])),min(255,int(b*t[2])),a)
 return out
for item,name,model,tint in MODELS:
 im=tinted(render_model(ROOT/'scripts/models'/(model+'.glb')),tint)
 mask=im.getchannel('A');im=im.convert('RGB').quantize(colors=6,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGBA');im.putalpha(mask)
 rects=rectangles(im)
 im.resize((32,32),Image.Resampling.NEAREST).save(OUT/(name+'.png'))
 data=[]
 for x,y,w,h,c in rects:
  if c not in palette:palette.append(c)
  data.extend([x,N-y-h,w,h,palette.index(c)+1])
 results.append((item,data));manifest[name]={'item':item,'rectangles':len(rects),'model':model+'.glb'}
 print(name,len(rects))
for item,(name,rows,pal) in ART.items():
 im=draw_art(rows,pal);rects=rectangles(im)
 im.resize((32,32),Image.Resampling.NEAREST).save(OUT/(name+'.png'))
 data=[]
 for x,y,w,h,c in rects:
  if c not in palette:palette.append(c)
  data.extend([x,N-y-h,w,h,palette.index(c)+1])
 results.append((item,data));manifest[name]={'item':item,'rectangles':len(rects),'pixel_art':True}
 print(name,len(rects))
# Bake the actual furnace model, including its opening and original material.
im=render_model(ROOT/'scripts/models/furnace.glb')
mask=im.getchannel('A');im=im.convert('RGB').quantize(colors=6,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGBA');im.putalpha(mask)
im.resize((32,32),Image.Resampling.NEAREST).save(OUT/'furnace.png');data=[]
for x,y,w,h,c in rectangles(im):
 if c not in palette:palette.append(c)
 data.extend([x,N-y-h,w,h,palette.index(c)+1])
results.append((22,data));manifest['furnace']={'item':22,'rectangles':len(data)//5}
# Flat arrays stay below the interpreter's 1024-entry per-table ceiling.
assert all(len(data)<=1024 for _,data in results)
lines=['-- Generated by tools/render_inventory_icons.py. UI assets only.','function inventory_icon_data()','inv_pixels = {']
for item,data in results:lines.append('['+str(item)+']={'+','.join(map(str,data))+'},')
lines.extend(['}','inv_colors = {'])
for c in palette:lines.append('{'+','.join(f'{v/255:.4f}' for v in c[:3])+'},')
lines.extend(['}','end'])
(ROOT/'scripts/inventory_pixels.lua').write_text('\n'.join(lines)+'\n')
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
# Review sheet: each actual output, nearest filtering, against a slot-like background.
sheet=Image.new('RGB',(400,((len(results)+4)//5)*100),(28,34,43));d=ImageDraw.Draw(sheet)
for k,name in enumerate(manifest):
 x=(k%5)*80;y=(k//5)*100
 sheet.paste(Image.open(OUT/(name+'.png')).resize((72,72),Image.Resampling.NEAREST),(x+4,y),Image.open(OUT/(name+'.png')).resize((72,72),Image.Resampling.NEAREST))
 d.text((x+3,y+76),name,fill=(222,227,230))
sheet.save(OUT/'contact_sheet.png')
print('Total rectangles:',sum(len(data)//5 for _,data in results),'table values:',sum(len(data) for _,data in results)+len(palette)*3)
