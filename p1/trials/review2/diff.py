import re,sys,glob,os
# Pairs each block of OLD with its NEW twin and prints the lines that only one of them has
for f in sorted(glob.glob(sys.argv[1]+'/*.txt')):
    blocks=[]; cur=None
    for l in open(f,encoding='utf-8',errors='replace'):
        l=l.rstrip('\n')
        m=re.match(r'== (.*?) \| (OLD|NEW) run (\d) \| (.*) \| (exit \d+)',l)
        if m: cur=[m.groups(),[]]; blocks.append(cur)
        elif cur: cur[1].append(re.sub(r'run-(\S+?)-(OLD|NEW)',r'run-\1',l))
    d={}
    for (n,t,r,c,e),ls in blocks: d.setdefault((n,c,r),{})[t]=(e,sorted(set(ls)))
    out=[]
    for k,v in d.items():
        if len(v)<2: out.append(('UNPAIRED',k)); continue
        o,n=v['OLD'],v['NEW']
        if o!=n: out.append((k,o[0],n[0],[x for x in o[1] if x not in n[1]],[x for x in n[1] if x not in o[1]]))
    print('#####',os.path.basename(f),len(d),'pairs,',len(out),'differ')
    for x in out:
        if x[0]=='UNPAIRED': print('  UNPAIRED',x[1]); continue
        print('  *',x[0],x[1],'->',x[2])
        for l in x[3]: print('      -',l[:215])
        for l in x[4]: print('      +',l[:215])
