//  ledger-lib.mjs -- the REAL escrow agent, off-ship, for tools/sepolia-reserve.mjs: every step so far is
//  replayed from birth by tools/ledger-eval.py, with a clock we give it.  The driver is the one in
//  sepolia-proof.mjs, plus %wk, the wake that makes the ledger sign what is due.
import { spawnSync } from 'child_process';
import { REPO } from './mint-lib.mjs';

export const hx = (v) => { let s = BigInt(v).toString(16), o = []; while (s.length > 4) { o.unshift(s.slice(-4)); s = s.slice(0, -4); } o.unshift(s); return '0x' + o.join('.'); };
export const ud = (n) => BigInt(n).toString().replace(/\B(?=(\d{3})+$)/g, '.');
const cord = (s) => `'${s.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/[\x00-\x1f]/g, (c) => '\\' + c.charCodeAt(0).toString(16).padStart(2, '0'))}'`;
const da = (unix) => `(add ~1970.1.1 (mul ${ud(unix)} ~s1))`;
const op = (k) => (what, now, path, vase, body = '') => `[${cord(what)} ${da(now)} ~zod %${k} ${path} ${cord(body)} ${vase}]`;
export const ad = (what, now, a) => op('ad')(what, now, '/', `!>(\`admin\`${a})`);
export const ac = (what, now, a) => op('ac')(what, now, '/', `!>(\`action\`${a})`);
export const pk = (what, now, p, as = 'noun') => op('pk')(what, now, p, '!>(~)', as);
export const wk = (what, now) => op('wk')(what, now, '/', '!>(~)');
//  a node's reply, on the wire the ledger's own request went out on
export const nt = (what, now, ask) => { const [, k, id, n] = ask.wire.split('/'); return op('nt')(what, now, `/${k}/(scot %t ${cord(ask.id ?? id)})/${n}`, '!>(~)', ask.reply); };

const DRIVER = `
=/  hexd  |=([n=@ud x=@ux] ^-(tape (weld "0x" (hex-nibbles:ad n x))))
=/  bol
  |=  [src=ship now=@da]
  =/  b  *bowl:gall
  b(our ~zod, src src, now now)
=/  pml
  |=  [nam=tape id=tape p=permit]
  ^-  tape
  ;:  weld  nam  " id="  id  " to="  (hexd 40 to.p)  " amount="  (a-co:co amt.p)
    " id-hash="  (hexd 64 id.p)  " deadline="  (a-co:co deadline.p)
    " digest="  (hexd 64 digest.p)  " v="  (a-co:co v.p)  " r="  (hexd 64 r.p)  " s="  (hexd 64 s.p)
  ==
=/  go
  |=  [a=agent:gall ops=(list [what=@t now=@da src=ship k=@tas w=path b=@t v=vase])]
  ^-  wall
  =|  out=wall
  |-  ^-  wall
  ?~  ops  (flop out)
  =/  b  (bol src.i.ops now.i.ops)
  =/  k  k.i.ops
  =/  w  w.i.ops
  =/  n  (trip what.i.ops)
  ?:  =(%pk k)
    =/  r  (~(on-peek a b) w)
    =/  t=tape
      ?~  r  "~"
      ?~  u.r  "~"
      =/  v  q.u.u.r
      ?.  =('permit' b.i.ops)  (zing (wash [0 4.000] (sell v)))
      =/  p  ;;((unit permit) q.v)
      ?~  p  "NONE"
      (pml "PERMIT" (trip (rear w)) u.p)
    $(ops t.ops, out [:(weld "PEEK " n " = " t) out])
  =/  step
    |.  ^-  (quip card:agent:gall agent:gall)
    ?:  =(%ad k)  (~(on-poke a b) %fhlo-escrow-admin v.i.ops)
    ?:  =(%ac k)  (~(on-poke a b) %fhlo-escrow-action v.i.ops)
    ?:  =(%wk k)  (~(on-arvo a b) /sign \`sign-arvo\`[%behn %wake ~])
    %+  ~(on-arvo a b)  w
    ^-  sign-arvo
    :^  %iris  %http-response  %finished
    [[200 ~] \`['application/json' (as-octs:mimes:html b.i.ops)]]
  ::  +mule over an agent is a fuse-loop, so it only says whether the step
  ::  crashed; the step is pure, and is taken again for its result
  =/  r=(each ~ tang)  (mule |.(=/(x (step) ~)))
  ?:  ?=(%| -.r)
    =/  t=tape  (zing ^-(wall (turn \`tang\`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  (step)
  =/  cs=wall
    %+  murn  -.y
    |=  c=card:agent:gall
    ^-  (unit tape)
    =/  d=*  c
    ?.  ?=([%pass * %arvo %i %request *] d)  ~
    =/  h  ;;([%pass p=path %arvo %i %request h=request:http *] d)
    ?~  body.h.h  ~
    \`:(weld "ASK " n " = " (spud p.h) " " (trip url.h.h) " " (trip q.u.body.h.h))
  $(ops t.ops, a +.y, out (weld (flop cs) [(weld "TAKEN " n) out]))
=/  a0=agent:gall  +:~(on-init ag (bol ~zod ~2026.12.1))
`;

export function ledger() {
  const log = [];
  return (ops) => {
    log.push(...ops);
    const p = spawnSync('python3', ['-I', `${REPO}/tools/ledger-eval.py`], { input: DRIVER + `%+  go  a0\n:~\n${log.map((l) => '  ' + l).join('\n')}\n==\n`, encoding: 'utf8', maxBuffer: 1 << 26 });
    if (p.status !== 0) throw new Error('the ledger eval failed:\n' + p.stderr);
    const by = {};
    for (const l of p.stdout.split('\n')) {
      const m = l.match(/^(TAKEN|REFUSED|PEEK|ASK) (.*?)(?: = (.*))?$/);
      if (!m) continue;
      if (m[1] === 'ASK') { const [, wire, url, body] = m[3].match(/^(\S+) (\S+) (.*)$/); ((by[m[2]] ||= {}).asks ||= []).push({ wire, url, body }); } else Object.assign(by[m[2]] ||= {}, { how: m[1], text: m[3] || '' });
    }
    if (process.env.DEBUG_LEDGER) for (const [k, v] of Object.entries(by)) console.log(`    ${v.how} ${k} = ${(v.text || '').slice(0, 600)} ${JSON.stringify(v.asks || '')}`);
    return by;
  };
}
export const fields = (t) => Object.fromEntries(t.split(' ').slice(1).map((x) => x.split(/=(.*)/s).slice(0, 2)));
