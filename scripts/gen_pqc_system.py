import json,re,sys,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1]
S=R/'rtl/system'
REV='7e9a4d93ab072b7c59f89589d0eb2d90751330fb'
def read(name): return (S/(name+'.v')).read_text()
def write(name,s): (S/(name+'.v')).write_text(s)
def clean(s): return re.sub(r'/\*.*?\*/|//[^\n]*','',s,flags=re.S)
def schema(s,name):
    h=clean(s).split('module '+name,1)[1].split(');',1)[0]
    h=h[h.index('(')+1:]
    # Parameterized modules: skip parameter list.
    if h.lstrip().startswith('parameter'): h=h.split(')(',1)[1] if ')(' in h else h.split(') (',1)[1]
    a=re.split(r'\b(input|output)\b',h); d={}
    for i in range(1,len(a),2):
        v=re.sub(r'\b(wire|reg|logic)\b','',a[i+1]).strip()
        m=re.match(r'\[([^\]]+)\]',v); w='['+m[1]+']' if m else ''
        if m: v=v[m.end():]
        for k in v.strip().strip(',').split(','):
            k=k.strip(); assert re.fullmatch(r'\w+',k),k
            d[k]=(a[i],w)
    return d
def instance(s,mod,name):
    pat=rf'\b{mod}\s+(?:#\s*\([^;]*?\)\s*)?{name}\s*\((.*?)\)\s*;'
    h=re.search(pat,s,re.S); assert h,(mod,name)
    # Parse balanced named connections (including nested expressions).
    p={}; a=h[1]; i=0
    while i<len(a):
        m=re.match(r'\s*,?\s*\.(\w+)\s*\(',a[i:])
        if not m: assert not a[i:].strip(),a[i:]; break
        k=m[1]; j=i+m.end(); start=j; depth=1
        while depth:
            if a[j]=='(': depth+=1
            elif a[j]==')': depth-=1
            j+=1
        p[k]=a[start:j-1].strip(); i=j
    return h,p
def inst(mod,name,p): return mod+' '+name+'(\n'+',\n'.join(f' .{k}({v})' for k,v in p.items())+'\n);\n'
def add_ports(s,p):
    i=s.index(');'); return s[:i]+',\n'+',\n'.join(f'{d} wire {w} {k}' for k,(d,w) in p.items())+'\n'+s[i:]
def append(s,a):
    i=s.rindex('endmodule'); return s[:i]+a+'\n'+s[i:]
def rename(s,old,new): return re.sub(r'\bmodule\s+'+old+r'\b','module '+new,s,count=1)
def expose(s,mod,name,bus,prefix):
    h,p=instance(s,mod,name); decl={}; a=[]
    for k,(d,w) in bus.items():
        assert k in p,(mod,k)
        pin=prefix+k; decl[pin]=('output' if d=='input' else 'input',w)
        if p[k]: a.append(f'assign {pin}={p[k]};' if d=='input' else f'assign {p[k]}={pin};')
    s=s[:h.start()]+s[h.end():]
    return append(add_ports(s,decl),'\n'.join(a)),decl
def propagate(s,mod,name,new,decl):
    h,p=instance(s,mod,name); p.update({k:k for k in decl})
    return add_ports(s[:h.start()]+inst(new,name,p)+s[h.end():],decl)
def omit(s,mod,name):
    h,p=instance(s,mod,name);return s[:h.start()]+s[h.end():]
# Physical resource schemas. The ALU follows the shared vector engine.
X=schema((R/'rtl/keccak/cross_shake_dsc.v').read_text(),'cross_shake_dsc'); X['msg_len']=('input','[17:0]'); X.pop('clk')
M=schema((R/'rtl/memory/cross_tree_memory.v').read_text(),'cross_tree_memory');M.pop('clk')
V=schema(read('cross_vector_engine'),'cross_vector_engine');V.pop('clk');V={k:v for k,v in V.items() if not k.startswith('arith_')}
D=schema(read('cross_system_datapath'),'cross_system_datapath');D.pop('clk')
# Flatten only the resource boundaries, preserving existing FSMs.
a,mp=expose(read('cross_tree_unit_client'),'cross_tree_memory','u_memory',M,'m_');write('cross_p56_tree',rename(a,'cross_tree_unit_client','cross_p56_tree'))
a=propagate(read('cross_system_core'),'cross_tree_unit_client','u_tree','cross_p56_tree',mp)
a,xp=expose(a,'cross_shake_dsc','u_shake',X,'x_')
a=omit(a,'cross_arithmetic_unit_timing','u_arithmetic');a=append(a,"assign arith_result=9'd0; assign arith_valid=1'b0;")
write('cross_p56_core',rename(a,'cross_system_core','cross_p56_core'))
a=propagate(read('cross_system_datapath'),'cross_system_core','u_core','cross_p56_core',{**mp,**xp})
a,vp=expose(a,'cross_vector_engine','u_vector',V,'v_')
a=append(a,"assign arith_field_sel=2'd0; assign arith_opcode=2'd0; assign arith_a=9'd0; assign arith_b=9'd0;")
write('cross_p56_datapath',rename(a,'cross_system_datapath','cross_p56_datapath'))
a,kp=expose(read('cross_keygen'),'cross_system_datapath','u_datapath',D,'d_');write('cross_p56_keygen',rename(a,'cross_keygen','cross_p56_keygen'))
a,cp=expose(read('cross_sign_chall2'),'cross_shake_dsc','u_xof',X,'c_');write('cross_p56_chall2',rename(a,'cross_sign_chall2','cross_p56_chall2'))
a=read('cross_sign_full').replace('`include "cross_sign_full_shared.vh"',(S/'cross_sign_full_shared.vh').read_text())
a,sp=expose(a,'cross_system_datapath','u_shared',D,'d_');a=propagate(a,'cross_sign_chall2','u_chall2','cross_p56_chall2',cp)
a=append(add_ports(a,{'c_active':('output','')}),'assign c_active=stage==CH2;');write('cross_p56_sign',rename(a,'cross_sign_full','cross_p56_sign'))
a=read('cross_verify_full').replace('`include "cross_verify_full_shared.vh"',(S/'cross_verify_full_shared.vh').read_text())
a,ux=expose(a,'cross_shake_dsc','u_shared_x',X,'x_');a,um=expose(a,'cross_tree_memory','u_shared_m',M,'m_');a,uv=expose(a,'cross_vector_engine','u_shared_v',V,'v_')
# Verify ALU uses positional ports: remove exact existing instance.
a,n=re.subn(r'\bcross_arithmetic_unit_timing\s+alu\s*\([^;]*\);','',a);assert n==1
write('cross_p56_verify',rename(a,'cross_verify_full','cross_p56_verify'))
# Connect controllers and physical resources.
lines=[]; maps={}
def wire(k,w): lines.append(f'wire {w} {k};');return k
def external(tag,p):
    maps.setdefault(tag,{}).update({k:wire(tag+'_'+k,w) for k,(d,w) in p.items()})
for tag,p in [('k',kp),('s',{**sp,**cp,'c_active':('output','')}),('f',{**ux,**um,**uv}),('d',{**mp,**xp,**vp})]:external(tag,p)
def route(bus,prefix,owners):
    result={}
    for k,(d,w) in bus.items():
        pin=wire('p_'+prefix+k,w);result[k]=pin
        if d=='input':
            expr=''.join(f'({cond}) ? {tag}_{pre}{k} : ' for cond,tag,pre in owners)+( 'client_rst_n' if k=='rst_n' else '0')
            if k=='rst_n': expr='client_rst_n && ('+expr+')'
            lines.append(f'assign {pin}={expr};')
        else:
            for cond,tag,pre in owners:lines.append(f'assign {tag}_{pre}{k}=({cond}) ? {pin} : 0;')
    return result
pd=route(D,'d_',[('kg','k','d_'),('sg','s','d_')])
px=route(X,'x_',[('sg&&s_c_active','s','c_'),('kg||(sg&&!s_c_active)','d','x_'),('vf','f','x_')])
pm=route(M,'m_',[('kg||sg','d','m_'),('vf','f','m_')])
pv=route(V,'v_',[('kg||sg','d','v_'),('vf','f','v_')])
common=dict(clk='clk',rst_n='client_rst_n',profile='pid',in_data='in_data')
def host(tag,pre):return dict(common,start=pre+'_start',in_valid=f'run&&{tag}&&in_valid',in_ready=pre+'_ir',busy='',done=pre+'_done',error=pre+'_error')
def mem(tag,pre):return dict(mem_valid=pre+'_mv',mem_ready=f'run&&{tag}&&mem_ready',mem_addr=pre+'_ma',mem_wdata=pre+'_wd',mem_wstrb=pre+'_ws',mem_rvalid=f'run&&{tag}&&mem_rvalid',mem_rready=pre+'_rr',mem_rdata='mem_rdata')
lines.append(inst('cross_p56_keygen','u_kg',dict(host('kg','kg'),out_data='kg_data',out_valid='kg_ov',out_ready='run&&kg&&out_ready',out_is_pk='kg_pk',out_index='kg_idx',out_last='',**maps['k'])))
lines.append(inst('cross_p56_sign','u_sg',dict(host('sg','sg'),message_len='mlen',out_data='sg_data',out_valid='sg_ov',out_ready='run&&sg&&out_ready',out_index='sg_idx',out_kind='sg_kind',**mem('sg','sg'),**maps['s'])))
lines.append(inst('cross_p56_verify','u_vf',dict(host('vf','vf'),pk_len='pklen',message_len='mlen',signature_len='siglen',in_last='in_last',verified='vf_verified',**mem('vf','vf'),**maps['f'])))
lines.append(inst('cross_p56_datapath','u_dp',dict(clk='clk',**pd,**maps['d'])))
lines.append(inst('cross_shake_dsc #(.MSG_W(18), .INPUT_PIPELINE(1))','u_shake',dict(clk='clk',**px)))
lines.append(inst('cross_tree_memory','u_tree',dict(clk='clk',**pm)))
lines+=['wire [1:0] af,ao; wire [8:0] aa,ab,ar; wire av;', 'cross_arithmetic_unit_timing u_alu(clk,af,ao,aa,ab,ar,av);']
lines.append(inst('cross_vector_engine','u_vec',dict(clk='clk',**pv,arith_field='af',arith_op='ao',arith_a='aa',arith_b='ab',arith_result='ar',arith_valid='av')))
(S/'cross_pqc_system_shared.vh').write_text('\n'.join(lines)+'\n')
# Source manifest and virtual-pin Quartus evaluation.
src=[]
for name in ('keygen','sign_full','verify_full'):
    for p in (R/f'tb/system/{name}_sources.txt').read_text().splitlines():
        if p.startswith('rtl/') and p not in src:src.append(p)
old={'cross_tree_unit_client','cross_system_core','cross_system_datapath','cross_keygen','cross_sign_chall2','cross_sign_full','cross_verify_full'}
src=[p for p in src if Path(p).stem not in old]+[f'rtl/system/cross_p56_{n}.v' for n in ('tree','core','datapath','keygen','chall2','sign','verify')]+['rtl/system/cross_pqc_system.v']
assert all((R/p).is_file() for p in src)
(R/'tb/system/pqc_system_sources.txt').write_text('\n'.join(src+['tb/system/tb_cross_pqc_system.sv'])+'\n')
name='cross_pqc_system_eval';P=R/'quartus/system'/name;P.mkdir(parents=True,exist_ok=True)
qsf=['set_global_assignment -name FAMILY "Cyclone IV E"','set_global_assignment -name DEVICE EP4CE115F29C7','set_global_assignment -name TOP_LEVEL_ENTITY cross_pqc_system','set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files','set_global_assignment -name SEARCH_PATH ../../../rtl/system','set_global_assignment -name NUM_PARALLEL_PROCESSORS 4','set_location_assignment PIN_Y2 -to clk','set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk',f'set_global_assignment -name SDC_FILE {name}.sdc']
qsf += [f'set_global_assignment -name VERILOG_FILE "../../../{p}"' for p in src]
for k,(d,w) in schema(read('cross_pqc_system'),'cross_pqc_system').items():
    if k=='clk':continue
    pins=[k] if not w else [f'{k}[{i}]' for i in range(int(w[1:].split(':')[0])+1)]
    qsf += [f'set_instance_assignment -name VIRTUAL_PIN ON -to {p}' for p in pins]
(P/(name+'.qsf')).write_text('\n'.join(qsf)+'\n');(P/(name+'.qpf')).write_text(f'PROJECT_REVISION = "{name}"\n');(P/(name+'.sdc')).write_text('create_clock -name clk -period 20.000 [get_ports clk]\nderive_clock_uncertainty\n')
(P/'timing_diagnostics.tcl').write_text(f'project_open {name}\ncreate_timing_netlist\nread_sdc\nupdate_timing_netlist\nreport_ucp -summary -file unconstrained_paths.rpt\ncheck_timing -file timing_diagnostics.rpt\ndelete_timing_netlist\nproject_close\n')
print(f'PASS: generated 7 resource clients, {len(src)} RTL sources, Quartus project')
if '--rtl-only' in sys.argv:sys.exit(0)
# Build chained oracle from Sign corpus, not the unrelated P5.3 seed corpus.
base=R/'results/verification'; meta=json.loads((base/'verify_reference_summary.json').read_text());assert meta['reference_revision']==REV
assert len(meta['jobs'])==36
(R/'tb/system/vectors').mkdir(parents=True,exist_ok=True)
rows=[]
with (R/'tb/system/vectors/pqc_system.txt').open('w') as f:
    f.write('36\n')
    for cid,j in enumerate(meta['jobs']):
        pid,ci=divmod(cid,2);assert (j['profile'],j['case'])==(pid,ci)
        d=json.loads((base/f'sign_reference/profile_{pid:02d}/case_{ci}.json').read_text())
        sk,pk,msg,sig=[bytes.fromhex(d[k]) for k in ('sk','pk','message','signature')]
        root,salt=[bytes.fromhex(x['data']) for x in d['rng_trace']['sign']]
        assert (d['profile'],d['case'])==(pid,ci)
        assert b''.join(bytes.fromhex(x['data']) for x in d['rng_trace']['keygen'])==sk
        assert hashlib.sha256(sig).hexdigest()==d['signature_sha256']
        assert len(root)*2==len(sk)==len(salt);assert (len(pk),len(msg),len(sig))==(j['pk_bytes'],j['message_bytes'],j['signature_bytes'])
        assert len(j['tests'])==11 and [x['expected'] for x in j['tests']]==[1]+[0]*10
        f.write(f'{cid} {pid} {len(sk)} {len(pk)} {len(msg)} {len(sig)}\n')
        for data in (sk,pk,root+salt,msg,sig):
            for k in range(0,len(data),64):f.write(' '.join(f'{v:02x}' for v in data[k:k+64])+'\n')
        for x in j['tests']:f.write(' '.join(str(x[k]) for k in ('target','offset','xor','expected'))+'\n')
        rows.append(dict(case=cid,profile=pid,sk=len(sk),pk=len(pk),message=len(msg),signature=len(sig)))
assert len(rows)==36
(base/'pqc_system_summary.json').write_text(json.dumps(dict(reference_revision=REV,jobs=rows),indent=2)+'\n')
print('PASS: 36 chained C key/sign/verify vectors')
