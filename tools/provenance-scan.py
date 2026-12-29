"""Token-level clone scan.  Comments are removed; tokens are compared exactly, and again with every
name, number and string blanked out, so renaming does not hide a copy."""
import re,sys,os,glob
SOLKW=set('''pragma solidity import from as contract interface library abstract is using for struct enum event error
modifier function constructor receive fallback returns return if else while do break continue try catch revert require assert
emit new delete mapping address bool string bytes bytes32 bytes4 uint uint256 uint8 uint16 uint32 uint64 uint128 int int256 public private
internal external view pure payable virtual override constant immutable indexed anonymous memory storage calldata unchecked
assembly true false this super msg sender value block timestamp number abi encode encodePacked keccak256 ecrecover type
let const var async await of in typeof null undefined throw switch case default export class extends'''.split())
TOK=re.compile(r'''//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|0x[0-9a-fA-F]+|\d[\d_.]*|[A-Za-z_$][\w$]*|=>|==|!=|<=|>=|&&|\|\||\+\+|--|\*\*|<<|>>|[-+*/%]=|\S''',re.S)
def lex(s):
    out=[]
    for m in TOK.finditer(s):
        t=m.group()
        if t.startswith(('//','/*')): continue
        out.append((t,s.count('\n',0,m.start())+1))
    return out
def norm(t):
    if t[0] in '"\'': return 'S'
    if t[0].isdigit(): return 'N'
    if re.match(r'[A-Za-z_$]',t) and t not in SOLKW: return 'I'
    return t
def comments(s):
    c=' '.join(m.group(1) or m.group(2) or '' for m in re.finditer(r'//([^\n]*)|/\*(.*?)\*/',s,re.S))
    return [(w.lower(),0) for w in re.findall(r"[A-Za-z0-9']+",c)]
def load(ds,mode):
    r={}
    for d in ds.split(','):
        for f in glob.glob(d+'/**/*',recursive=True) if os.path.isdir(d) else [d]:
            if not os.path.isfile(f) or not f.endswith(('.sol','.mjs','.js','.ts','.tsx','.html','.sh','.py')): continue
            s=open(f,encoding='utf8',errors='replace').read()
            if os.environ.get('NOIMPORT'): s=re.sub(r'^\s*(import\b[^;]*;|pragma[^;]*;)',lambda m:'\n'*m.group().count('\n'),s,flags=re.M)
            t=comments(s) if mode=='comments' else lex(s)
            r[f]=([norm(x) if mode=='norm' else x for x,_ in t],[l for _,l in t],[x for x,_ in t])
    return r
def index(c,k):
    ix={}
    for f,(t,_,_) in c.items():
        for i in range(len(t)-k+1): ix.setdefault(tuple(t[i:i+k]),[]).append((f,i))
    return ix
def runs(a,b,k):
    """maximal common runs >= k tokens, de-duplicated by the text on our side"""
    ix=index(b,k); best={}
    for f,(t,ln,raw) in a.items():
        done={}
        for i in range(len(t)-k+1):
            for g,j in ix.get(tuple(t[i:i+k]),()):
                if done.get((g,j-i),-1)>i: continue
                u=b[g][0]; n=k
                while i+n<len(t) and j+n<len(u) and t[i+n]==u[j+n]: n+=1
                done[(g,j-i)]=i+n
                key=tuple(raw[i:i+n]); 
                if key not in best or best[key][0]<n: best[key]=(n,f,ln[i] ,g,b[g][1][j],' '.join(b[g][2][j:j+n]))
    return sorted(((v[0],' '.join(k_),v) for k_,v in best.items()),reverse=True)
if __name__=='__main__':
    mode,k,a,b=sys.argv[1],int(sys.argv[2]),load(sys.argv[3],sys.argv[1]),load(sys.argv[4],sys.argv[1])
    libs=load(sys.argv[5],mode) if len(sys.argv)>5 else None
    rs=runs(a,b,k); libix=index(libs,k) if libs else {}
    # drop runs contained in a longer one
    keep=[]
    for r in rs:
        if not any((' '+r[1]+' ') in (' '+q[1]+' ') for q in keep): keep.append(r)
    print(f'mode={mode} k={k} ours={len(a)} files/{sum(len(x[0]) for x in a.values())} tokens, other={len(b)} files/{sum(len(x[0]) for x in b.values())} tokens; distinct runs={len(keep)}, longest={keep[0][0] if keep else 0}')
    top=int(os.environ.get('TOP','25'))
    for n,txt,v in keep[:top]:
        inlib=''
        if libs:
            t=[norm(x) if mode=='norm' else x for x in txt.split(' ')] if False else a[v[1]][0]
            i=next(i for i in range(len(t)) if ' '.join(a[v[1]][2][i:i+n])==txt)
            w=t[i:i+n]; whole=False
            for g,j in libix.get(tuple(w[:k]),()):
                if libs[g][0][j:j+n]==w: whole=os.path.relpath(g); break
            inlib=f' [IN LIB {whole}]' if whole else ' [not in libs]'
        if os.environ.get('SUMMARY'): continue
        print(f'{n:4} {os.path.basename(v[1])}:{v[2]} ~ {os.path.basename(v[3])}:{v[4]}{inlib}\n       ours:  {txt[:400]}'+('' if os.environ.get('OURSONLY') else f'\n       other: {v[5][:400]}'))
