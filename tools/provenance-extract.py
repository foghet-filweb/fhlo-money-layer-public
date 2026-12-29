import subprocess,sys,os
repo,refs,out,prefix,mode=sys.argv[1:6]
g=lambda *a:subprocess.run(['git','-C',repo,*a],capture_output=True,check=True).stdout
seen={}; n_skip=[]
for l in g('rev-list','--objects',*refs.split(',')).decode().splitlines():
    h,_,p=l.partition(' ')
    if not p.startswith(prefix if prefix!='-' else ''): continue
    if mode=='sol' and not p.endswith('.sol'): continue
    if mode=='solown' and (not p.endswith('.sol') or p.startswith('lib/')): continue
    if mode=='js' and (not p.endswith(('.mjs','.js','.ts','.tsx','.html','.sh','.py')) or p.startswith('lib/')): continue
    seen.setdefault((p,h),1)
os.makedirs(out,exist_ok=True)
for p,h in seen:
    if g('cat-file','-t',h).strip()!=b'blob': n_skip.append(p); continue
    b,e=os.path.splitext(p)
    f=os.path.join(out,b.replace('/','__')+'@'+h[:8]+e)
    open(f,'wb').write(g('cat-file','blob',h))
print(out,len(seen)-len(n_skip),'files; directories skipped:',sorted(set(n_skip)))
