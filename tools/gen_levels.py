# -*- coding: utf-8 -*-
"""Level generator + uniqueness verifier for One Extra Stroke."""
import json, itertools, random, sys

SEG = {"a":1,"b":2,"c":4,"d":8,"e":16,"f":32,"g":64}
DIGITS = {
 "0":"abcdef","1":"bc","2":"abged","3":"abgcd","4":"fgbc",
 "5":"afgcd","6":"afgecd","7":"abc","8":"abcdefg","9":"abcdfg",
}
MASK = {}
for d,segs in DIGITS.items():
    m=0
    for s in segs: m|=SEG[s]
    MASK[m]=d
VALID=set(MASK)

def toggle(mask, bit):
    return mask ^ (1<<bit)

def segs_str(mask):
    return "".join(k for k,v in SEG.items() if mask & v)

def make_board(expr):
    """expr like '3+5=8' -> list of dict tokens"""
    toks=[]
    for ch in expr:
        if ch.isdigit():
            toks.append({"kind":"digit","mask":sum(SEG[s] for s in DIGITS[ch])})
        else:
            toks.append({"kind":"op","sym":ch})
    return toks

def eval_expr(toks):
    """evaluate with digits; returns True/False/None if invalid glyph"""
    s=""
    for t in toks:
        if t["kind"]=="digit":
            d=MASK.get(t["mask"])
            if d is None: return None
            s+=d
        else:
            s+=t["sym"]
    if s.count("=")!=1: return False
    l,r=s.split("=")
    try:
        return eval(l)==eval(r)
    except Exception:
        return False

def board_str(toks):
    out=""
    for t in toks:
        if t["kind"]=="digit":
            out+=MASK.get(t["mask"],"?")
        else: out+=t["sym"]
    return out

def solutions(toks):
    """all single-stroke toggles on digit glyphs that yield a valid true board"""
    sols=[]
    for i,t in enumerate(toks):
        if t["kind"]!="digit": continue
        for b in range(7):
            m=toggle(t["mask"],b)
            if m not in VALID: continue
            t2=[dict(x) for x in toks]
            t2[i]=dict(t, mask=m)
            if eval_expr(t2):
                sols.append((i,b,board_str(t2)))
    return sols

def false_board(expr, idx, bit):
    toks=make_board(expr)
    toks[idx]["mask"]=toggle(toks[idx]["mask"],bit)
    return toks

def gen_candidates(templates):
    """templates yields (expr, tag). Return dict of good wrong boards."""
    good={}
    for expr,tag in templates:
        if not eval_expr(make_board(expr)): continue
        toks=make_board(expr)
        for i,t in enumerate(toks):
            if t["kind"]!="digit": continue
            for b in range(7):
                m=toggle(t["mask"],b)
                if m not in VALID: continue
                start=[dict(x) for x in toks]
                start[i]=dict(t, mask=m)
                if eval_expr(start): continue
                sols=solutions(start)
                if len(sols)!=1: continue
                si,sb,final=sols[0]
                # solution type: does it restore original expr (undo) or produce a new true equation?
                kind="undo" if final==expr else "new"
                if kind=="new" and si==i and sb==b: kind="undo"
                key=(board_str(start), final)
                if key in good: continue
                good[key]={"start":board_str(start),"final":final,"tag":tag,"kind":kind,
                           "solve":[si,sb]}
    return good

def templates_add():
    out=[]
    for a in range(1,10):
        for b in range(1,10):
            c=a+b
            if c<=9: out.append((f"{a}+{b}={c}","add1"))
    return out

def templates_sub():
    out=[]
    for a in range(2,10):
        for b in range(1,a):
            out.append((f"{a}-{b}={a-b}","sub1"))
    return out

def templates_add2():
    out=[]
    for a in range(10,100):
        for b in range(10,100):
            c=a+b
            if c<100: out.append((f"{a}+{b}={c}","add2"))
    return out

def templates_sub2():
    out=[]
    for a in range(11,100):
        for b in range(10,100):
            c=a-b
            if 0<=c<100: out.append((f"{a}-{b}={c}","sub2"))
    return out

def templates_mixed():
    out=[]
    # a+b-c=d, a+b=c+d, a-b+c=d with 1-2 digit numbers
    rng=random.Random(7)
    for _ in range(4000):
        a=rng.randint(2,40); b=rng.randint(2,40); c=rng.randint(2,40)
        if a+b-c>0: out.append((f"{a}+{b}-{c}={a+b-c}","mix"))
        out.append((f"{a}+{b}={a+b}","add2"))
    rng=random.Random(11)
    for _ in range(3000):
        a=rng.randint(10,60); b=rng.randint(2,30)
        out.append((f"{a}-{b}={a-b}","add2"))
    return out

def templates_mul():
    out=[]
    for a in range(2,10):
        for b in range(2,10):
            out.append((f"{a}*{b}={a*b}","mul"))
    return out

if __name__=="__main__":
    rng=random.Random(42)
    out=[]
    def take(ts,n,stype):
        pool=gen_candidates(ts)
        items=[v for v in pool.values() if v["tag"]==stype]
        rng.shuffle(items)
        # prefer 'new' solutions where available
        items.sort(key=lambda x: (x["kind"]!="new",))
        for it in items[:n]:
            out.append(it)
        print(stype,len(items),file=sys.stderr)

    take(templates_add(),10,"add1")
    take(templates_sub(),10,"sub1")
    take(templates_add2(),10,"add2")
    take(templates_sub2(),10,"sub2")
    take(templates_mixed(),10,"mix")
    take(templates_mul(),10,"mul")
    print(len(out),file=sys.stderr)
    print(json.dumps(out,indent=1))
