#!/usr/bin/env python3
"""Tkinter GUI: replay existing logs or explicitly enable live Tcl hardware runs."""
import argparse, datetime, queue, re, shutil, subprocess, threading
from pathlib import Path
from p6_today import inventory, verify_log

HW=Path('results/hardware/p6')
ROW=re.compile(r'^RESULT (\S+) profile=(\d+) in=(\d+) out=(\d+) verified=(\d+) cycles=(\d+) core_ms=([\d.]+) host_ms=(\d+)$')

def row(line):
    m=ROW.match(line.strip())
    return m.groups() if m else None

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--live',action='store_true');args=ap.parse_args()
    import tkinter as tk
    from tkinter import ttk, filedialog, messagebox
    cases={c['case']:c for c in inventory() if c['fit']};HW.mkdir(parents=True,exist_ok=True)
    root=tk.Tk();root.title('CROSS P6 R01 | DE2-115 | 50 MHz');root.geometry('1100x720')
    q=queue.Queue();running=False
    status=tk.StringVar(value='LIVE available — no device connection yet' if args.live else 'OFFLINE — log replay only (no JTAG access)')
    ttk.Label(root,text='CROSS FPGA Accelerator — P6 R01',font=('Segoe UI',17,'bold')).pack(anchor='w',padx=12,pady=(12,4))
    ttk.Label(root,textvariable=status,wraplength=1000).pack(anchor='w',padx=12)
    tools=ttk.Frame(root);tools.pack(fill='x',padx=12,pady=8)
    cid=tk.StringVar(value='18');how=tk.StringVar(value='valid')
    ttk.Label(tools,text='Case').pack(side='left');cbox=ttk.Combobox(tools,textvariable=cid,values=[str(x) for x in sorted(cases)],state='readonly',width=6);cbox.pack(side='left',padx=4)
    ttk.Combobox(tools,textvariable=how,values=['valid','quick','all'],state='readonly',width=8).pack(side='left',padx=4)
    cols=('operation','profile','input B','output B','verified','cycles','FPGA ms','Host ms')
    tree=ttk.Treeview(root,columns=cols,show='headings',height=11)
    for name in cols:tree.heading(name,text=name);tree.column(name,width=125 if name=='operation' else 93,anchor='center')
    tree.pack(fill='x',padx=12)
    bar=ttk.Progressbar(root,maximum=100);bar.pack(fill='x',padx=12,pady=6)
    pane=ttk.Frame(root);pane.pack(fill='both',expand=True,padx=12,pady=(0,12))
    log=tk.Text(pane,height=12,wrap='word',font=('Consolas',10));scroll=ttk.Scrollbar(pane,command=log.yview);log.configure(yscrollcommand=scroll.set);scroll.pack(side='right',fill='y');log.pack(fill='both',expand=True)
    def clear():
        for item in tree.get_children():tree.delete(item)
        log.delete('1.0','end');bar['value']=0
    def show_line(line):
        log.insert('end',line.rstrip('\n')+'\n');log.see('end')
        r=row(line)
        if r:tree.insert('', 'end',values=r)
        p=re.search(r'(UPLOAD|DOWNLOAD) (\d+)/(\d+) bytes',line)
        if p:bar['value']=100*int(p[2])/int(p[3]);status.set(f'{p[1]} {p[2]}/{p[3]} bytes (current transfer)')
    def load():
        if running:return
        path=filedialog.askopenfilename(initialdir=str(HW),filetypes=[('Log files','*.log'),('All files','*.*')])
        if not path:return
        clear()
        for line in Path(path).read_text(encoding='utf-8',errors='replace').splitlines():show_line(line)
        status.set('OFFLINE REPLAY — '+Path(path).name+' (display only; not a new hardware result)')
    def launch(mode):
        nonlocal running
        if running or not args.live:return
        if not messagebox.askyesno('Exclusive JTAG access','Confirm coverage has FINISHED, no other quartus_stp/Programmer is using JTAG, and the correct R01 SOF is loaded. Start hardware test?'):return
        stp=shutil.which('quartus_stp') or shutil.which('quartus_stp.exe')
        if not stp:messagebox.showerror('PATH','quartus_stp not found; start GUI from configured Git Bash');return
        selected=int(cid.get());kind=how.get();stamp=datetime.datetime.now().strftime('%Y%m%d_%H%M%S_%f')
        tag='smoke' if mode=='smoke' else f'case{selected}_{kind}'
        path=HW/f'{tag}_gui_{stamp}.log'
        cmd=[stp,'-t','scripts/p6/p6_host.tcl',mode]+([] if mode=='smoke' else [str(selected),kind])
        clear();running=True;status.set('LIVE — running '+tag);live_btn.configure(state='disabled');smoke_btn.configure(state='disabled');open_btn.configure(state='disabled')
        def worker():
            rc=-1
            try:
                with path.open('x',encoding='utf-8') as f:
                    proc=subprocess.Popen(cmd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding='utf-8',errors='replace',bufsize=1)
                    for line in proc.stdout:f.write(line);f.flush();q.put(('line',line))
                    rc=proc.wait();f.write(f'\nExit status: {rc}\n')
                ok,why=verify_log(path.read_text(encoding='utf-8'),'smoke' if mode=='smoke' else 'case',selected,kind,cases.get(selected))
                q.put(('done',f'{"PASS" if rc==0 and ok else "FAIL"} — {tag}; exit={rc}; {why}; {path.name}'))
            except Exception as exc:q.put(('done',f'FAIL — {exc}'))
        threading.Thread(target=worker,daemon=True).start()
    open_btn=ttk.Button(tools,text='Open saved log',command=load);open_btn.pack(side='left',padx=8)
    live_btn=ttk.Button(tools,text='Run CROSS on FPGA',command=lambda:launch('case'),state='normal' if args.live else 'disabled');live_btn.pack(side='left',padx=4)
    smoke_btn=ttk.Button(tools,text='Run smoke',command=lambda:launch('smoke'),state='normal' if args.live else 'disabled');smoke_btn.pack(side='left',padx=4)
    def poll():
        nonlocal running
        while True:
            try:kind,value=q.get_nowait()
            except queue.Empty:break
            if kind=='line':show_line(value)
            else:
                running=False;status.set(value);show_line(value);live_btn.configure(state='normal');smoke_btn.configure(state='normal');open_btn.configure(state='normal')
        root.after(100,poll)
    def close():
        if running:messagebox.showinfo('Hardware test in progress','Wait for the current process to finish before closing this window.');return
        root.destroy()
    root.protocol('WM_DELETE_WINDOW',close);root.after(100,poll);root.mainloop()
if __name__=='__main__':main()
