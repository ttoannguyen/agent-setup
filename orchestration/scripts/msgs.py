import json,sys
s=open(sys.argv[1]).read(); dec=json.JSONDecoder(); i=0
while i<len(s):
    while i<len(s) and s[i].isspace(): i+=1
    if i>=len(s): break
    try: d,i=dec.raw_decode(s,i)
    except Exception: print("RAW",s[i:i+300]); break
    r=d.get("result",d)
    if r.get("_keepalive"): continue
    print({k:v for k,v in r.items() if k in("deliveryId","count","timedOut")} or str(r)[:500])
    for m in r.get("messages",[]):
        if m.get("type")!="heartbeat": print("\n##",m.get("type"),m.get("id"),m.get("subject")); print((m.get("body") or "")[:7000]); print(str(m.get("payload"))[:800])
