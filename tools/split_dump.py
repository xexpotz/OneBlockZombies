import sys,re,os,json
out=sys.argv[1]
for f in sys.argv[2:]:
    t=open(f,encoding='utf8',newline='').read()
    try:
        j=json.loads(t); t=j if isinstance(j,str) else j[0]['text']
    except Exception: pass
    for m in re.finditer(r'@@@@FILE (\w+)/(\w+)/(\w+)\r?\n(.*?)(?=\n@@@@(?:FILE|END))',t,re.S):
        d,n,c,s=m.groups(); ext={'LocalScript':'.client.luau','Script':'.server.luau'}.get(c,'.luau')
        os.makedirs(f'{out}/{d}',exist_ok=True); open(f'{out}/{d}/{n}{ext}','w',encoding='utf8',newline='').write(s.replace('\r\n','\n')); print(d,n,len(s))
