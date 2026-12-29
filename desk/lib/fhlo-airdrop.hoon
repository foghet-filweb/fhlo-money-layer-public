::  lib/fhlo-airdrop: Lazy Airdrop logic (money layer step 1)
::
::    Every arm here is pure -- the chain read is split into "build the
::    request" and "read the answer", with the agent doing the HTTP in
::    between -- so tests/lib/fhlo-airdrop tests the rules themselves,
::    including the decoding of real captured mainnet responses, and
::    app/fhlo-airdrop only wires them to Gall and to Iris.
::
/-  *fhlo-airdrop
|%
::  §1 the amount, fixed in the code; no caller ever supplies it
::
::    6,162 FHLO = 6,162 x 10^18 base units = 6162000000000000000000
::
++  one        ^~((pow 10 18))
++  claim-amt  ^~((mul 6.162 one))
::  §2 eligibility: read from Ethereum mainnet
::
::    This replaces step 1's hard-coded L1 test list.  Nothing here is a
::    stub any more: ++rpc-body builds a real eth_call and ++read-owner
::    decodes a real answer.
::
::    What is read: Azimuth.getOwner(uint32), on mainnet.  Azimuth holds
::    the registry's storage and Ecliptic is its logic contract -- the
::    two read the same `points` mapping -- and ownership is where a
::    point's L1 status actually lives, so the owner is the datum to
::    read.  Three cases:
::
::      owner 0x0                       the point was never spawned
::      owner 0x1111...1111             deposited to the L2 naive rollup
::      any other address               an L1 point
::
::    The deposit address is how Azimuth records an L2 point on L1: the
::    point is transferred to it and the rollup tracks the real owner.
::    Verified against mainnet while this was built -- 336 points are
::    held by it, among them two planets under ~marzod.
::
++  azimuth
  '0x223c067F8CF28ae173EE5CafEa60cA44C335fecB'
++  deposit-address
  ^~(`@ux`0x1111.1111.1111.1111.1111.1111.1111.1111.1111.1111)
++  default-rpc
  'https://ethereum-rpc.publicnode.com'
::  the first four bytes of keccak-256('getOwner(uint32)').
::
::    Re-derive it without a ship with tools/keccak.py:
::
::      python3 -I tools/keccak.py 'getOwner(uint32)'   ->  0x621b23e2
::
::    ++derive-selector below computes the same thing in zuse, and
::    test-selector-matches-keccak holds the two against each other, so
::    a byte-order slip in either one fails a test rather than quietly
::    calling the wrong function.
::
++  owner-selector  ^~(`@ux`0x621b.23e2)
::
++  derive-selector
  |=  sig=@t
  ^-  @ux
  =/  h=@ux  (keccak-256:keccak:crypto (as-octs:mimes:html sig))
  ::  zuse hands the digest back big-endian -- its first byte is the
  ::  atom's most significant -- so the four bytes we want are the high
  ::  four of a 32-byte atom.  Checked, not guessed: lib/naive.hoon on
  ::  this desk carries three event topics with the note that they were
  ::  "Generated with (keccak-256:keccak:crypto (as-octs:mimes:html
  ::  name))", and all three equal keccak-256 of the plain signature
  ::  read in that order (tools/keccak.py agrees on all three).
  ::
  (rsh [3 28] h)
::  wid hex digits of v, most significant first, zero-padded
::
++  hex-nibbles
  |=  [wid=@ud v=@]
  ^-  tape
  =/  digs=tape  "0123456789abcdef"
  =|  out=tape
  |-  ^-  tape
  ?:  =(0 wid)  out
  %=  $
    wid  (dec wid)
    v    (div v 16)
    out  [(snag (mod v 16) digs) out]
  ==
::  the eth_call data for one point: selector ++ the point as uint32
::
++  call-data
  |=  who=ship
  ^-  tape
  :(weld "0x" (hex-nibbles 8 owner-selector) (hex-nibbles 64 `@ud`who))
::  the JSON-RPC body; "latest" block, id 1, one call
::
::  a literal {, built from its byte.  In a hoon string {...} is
::  interpolation, and rather than lean on the \{ escape for a brace
::  this takes the character itself -- JSON is nothing but braces, and
::  this file has to compile the first time it is read.
::
++  ob  ^~(`tape`~[`@tD`123])
::
++  rpc-body
  |=  who=ship
  ^-  @t
  %-  crip
  ;:  weld
    ob
    "\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"eth_call\",\"params\":["
    ob
    "\"to\":\""
    (trip azimuth)
    "\",\"data\":\""
    (call-data who)
    "\"},\"latest\"]}"
  ==
::  hex digits to an atom; ~ if any character is not a hex digit
::
++  parse-hex
  |=  t=tape
  ^-  (unit @ux)
  ::  no digits at all is not a zero
  ::
  ?~  t  ~
  ::  the loop walks a fresh tape: looping on t itself would give the
  ::  trap a t the outer ?~ has already proved non-null, and its null
  ::  branch would be mint-vain
  ::
  =/  s=tape  t
  =|  acc=@ux
  |-  ^-  (unit @ux)
  ?~  s  `acc
  =/  d=(unit @ud)
    ?:  &((gte i.s '0') (lte i.s '9'))  `(sub i.s '0')
    ?:  &((gte i.s 'a') (lte i.s 'f'))  `(add 10 (sub i.s 'a'))
    ?:  &((gte i.s 'A') (lte i.s 'F'))  `(add 10 (sub i.s 'A'))
    ~
  ?~  d  ~
  $(s t.s, acc (add (mul 16 acc) u.d))
::  the owner out of a JSON-RPC answer: the 64 hex digits after
::  "result":"0x.  ~ if the node sent an error, or anything else we did
::  not ask for -- a failed read must never read as an owner.
::
++  read-owner
  |=  body=@t
  ^-  (unit @ux)
  =/  txt=tape  (trip body)
  =/  i=(unit @ud)  (find "\"result\":\"0x" txt)
  ?~  i  ~
  ::  the needle is 12 characters, so the hex starts 12 along; 11 would
  ::  leave the x and ++parse-hex would refuse every answer
  ::
  =/  rest=tape  (slag (add u.i 12) txt)
  ?.  (gte (lent rest) 64)  ~
  (parse-hex (scag 64 rest))
::  the owner, judged
::
++  judge
  |=  [owner=@ux when=@da]
  ^-  chain-answer
  ?:  =(0 owner)
    [%.n owner 'the point is not spawned on Azimuth' when]
  ?:  =(deposit-address owner)
    [%.n owner 'the point is on L2, not L1' when]
  [%.y owner '' when]
::  the clan half of the gate, which no chain read replaces
::
++  right-clan
  |=  who=ship
  ^-  ?
  ?=(?(%czar %king %duke) (clan:title who))
::  §3 state
::
::    state-0 and state-1 come up to state-2: grants, claims and the
::    total carry forward, the cache starts empty.
::
++  migrate
  |=  old=versioned-state
  ^-  state-2
  ?:  ?=(%2 -.old)  old
  ?:  ?=(%1 -.old)
    [%2 grants.old claims.old airdropped-total.old ~ ~ ~ default-rpc]
  [%2 ~ 0 0 ~ ~ ~ default-rpc]
::  §4 a claim, by the point itself
::
::    %grant   the new state
::    %answer  the answer the claimer gets, as a nack; nothing moved
::    %ask     the point has never been read: the agent acks, fires one
::             eth_call, and grants when the answer lands if it says L1.
::             A nack would roll the event back and lose the request
::             card with it, so this case cannot answer in words.
::
+$  claim-result
  $%  [%grant s=state-2]
      [%answer why=tape]
      [%ask why=tape]
  ==
::
++  claim
  |=  [s=state-2 who=ship when=@da]
  ^-  claim-result
  ::  1. the clan gate: no chain read can make a moon or a comet eligible
  ::
  ?.  (right-clan who)
    [%answer "refused"]
  ::  2. a point that already claimed is answered without a read
  ::
  ?:  (~(has by grants.s) who)
    [%answer "already claimed"]
  ::  3. what the chain said, if we have asked
  ::
  =/  ans=(unit chain-answer)  (~(get by chain.s) who)
  ?~  ans
    [%ask "never read: asking Azimuth, and the grant follows if it is L1"]
  ?.  l1.u.ans
    [%answer "refused: {(trip why.u.ans)}"]
  ::  4. eligible and unclaimed
  ::
  :-  %grant
  %_  s
    grants            (~(put by grants.s) who [claim-amt claim-amt when])
    claims            +(claims.s)
    airdropped-total  (add airdropped-total.s claim-amt)
  ==
::  §5 /x/totals: the two counters and the sum of every balance
::
++  totals-of
  |=  s=state-2
  ^-  totals
  :+  claims.s
    airdropped-total.s
  (roll (turn ~(val by grants.s) |=(g=grant balance.g)) add)
::
++  grant-of
  |=  [s=state-2 who=ship]
  ^-  grant
  (~(gut by grants.s) who *grant)
::  eligible, as far as the agent knows right now: the clan gate and a
::  cached chain answer that said yes.  An unread point is not eligible.
::
++  eligible
  |=  [s=state-2 who=ship]
  ^-  ?
  ?.  (right-clan who)  %.n
  =/  ans  (~(get by chain.s) who)
  ?~  ans  %.n
  l1.u.ans
--
