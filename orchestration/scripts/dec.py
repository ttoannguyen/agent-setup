import re,json,sys
s=open(sys.argv[1]).read(); dec=json.JSONDecoder()
for m in re.finditer('"id": *"(msg_[a-z0-9]+)"',s):
  seg=s[m.start():]
  g=lambda k:(re.search('"%s": *"([^"]*)"'%k,seg) or [None,None])[1]
  b=seg.find('"body"'); j=seg.find('"',b+6)
  print("---",m.group(1),g("from_handle"),g("type"),g("subject")); print(dec.raw_decode(seg[j:])[0][:3000])
