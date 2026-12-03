import math,json,subprocess,hashlib,struct
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
root=Path('/tmp/r3-chart-source');root.mkdir(exist_ok=True)
source=Path('NavigationFlight/Resources/Maps/navigation-north.pmtiles')
frames=[('40:499',1162,281),('40:565',370,185),('40:644',358,137),('40:723',408,267),('40:803',463,277),('40:872',463,120)]
def project(lat,lon):return [(lon+180)/360,(1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2]

plans=[];tiles=set()
for id,w,h in frames:
 coords=[(32.30,34.70),(32.31,34.83),(32.29,34.96),(32.30,35.10)] if id in ['40:644','40:872'] else [(32.18,34.83),(32.25,34.85),(32.32,34.87),(32.45,34.90)]
 route=[project(*p) for p in coords]
 xmin=min(p[0] for p in route);xmax=max(p[0] for p in route);ymin=min(p[1] for p in route);ymax=max(p[1] for p in route)
 scale=min((w-260)/(xmax-xmin),(h-(68 if id=='40:499' else 80))/(ymax-ymin))
 cx=(xmin+xmax)/2
 lo=(34.1106258+180)/360+w/(2*scale);hi=(35.9037947+180)/360-w/(2*scale)
 assert lo<=hi,(id,lo,hi)
 cx=max(lo,min(hi,cx))
 cy=(ymin+ymax)/2-14/scale
 x0=cx-w/(2*scale);y0=cy-h/(2*scale)
 z=max(8,min(13,math.ceil(math.log2(scale*2/256))));n=2**z
 needed=[]
 for y in range(math.floor(y0*n),math.ceil((y0+h/scale)*n)):
  for x in range(math.floor(x0*n),math.ceil((x0+w/scale)*n)):
   tiles.add((z,x,y));needed.append({'path':str(root/f'{z}-{x}-{y}.png'),'x':(x/n-x0)*scale*2,'y':(y/n-y0)*scale*2,'size':scale*2/n})
 points=[[(x-x0)*scale,(y-y0)*scale] for x,y in route]
 plans.append({'coordinatesWGS84':coords,'node':id,'width':w,'height':h,'pixelWidth':w*2,'pixelHeight':h*2,'zoom':z,'worldOrigin':[x0,y0],'pointsPerWorld':scale,'points':points,'tiles':needed,'output':str(root/(id.replace(':','-')+'.png'))})
def fetch(t):
 z,x,y=t;p=root/f'{z}-{x}-{y}.png'
 if not p.exists():
  r=subprocess.run(['pmtiles','tile',str(source),str(z),str(x),str(y)],capture_output=True,check=True)
  assert r.stdout[:8]==b'\x89PNG\r\n\x1a\n',(t,r.stderr)
  p.write_bytes(r.stdout)
 return {'z':z,'x':x,'y':y,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
with ThreadPoolExecutor(max_workers=8) as pool:tileManifest=list(pool.map(fetch,sorted(tiles)))
(root/'render-plan.json').write_text(json.dumps(plans,indent=2)+'\n')
(root/'source-provenance.json').write_text(json.dumps({'source':str(source),'sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'sourceBoundsWGS84':[34.0706258,31.1825535,35.9437947,33.4347366],'projection':'Web Mercator; one isotropic points/world scale per viewport','fixtureWGS84':[[32.18,34.83],[32.25,34.85],[32.32,34.87],[32.45,34.9]],'tiles':tileManifest,'viewports':plans},indent=2)+'\n')
print('Prepared',len(plans),'viewports from',len(tiles),'real archive tiles')
