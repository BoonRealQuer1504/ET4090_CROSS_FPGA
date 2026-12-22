"""CROSS Security Studio R02: desktop UI only; reuse frozen P7 services.
Default MOCK is NOT cryptographic security. No auto-detection or fallback.
Run --ui-selftest for offline Tk + Mock + injected transport-error checks.
"""
import argparse
from datetime import datetime
from pathlib import Path
import queue
import re
import subprocess
import sys
import tempfile
import threading
import time
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

P7_DIR = Path(__file__).resolve().parents[1] / 'p7'
sys.path.insert(0, str(P7_DIR))
import p7_gui as p7
from p7_backend import BackendError, PROFILE, SIG_BYTES
from p7_faults import CASE_COUNT

BG, PANEL, FIELD, EDGE = '#101827', '#19263a', '#111c2e', '#304158'
FG, MUTED, ACCENT, GREEN, RED, AMBER = '#e8eff9', '#a4b5ca', '#55d6be', '#7de3a5', '#ff8c92', '#ffce7b'
PAGES = ('Overview', 'Key Management', 'Sign Data', 'Verify Data', 'Reference Vectors',
         'Fault Laboratory', 'SPARK Attestation', 'Session History')


def spark_demo(studio, path=''):
    """Run original P7 SPARK outer demo with strict marker/exit validation."""
    script = P7_DIR / 'p7_spark.py'
    cmd = [sys.executable, str(script)]
    if studio.mode == 'hardware':
        if studio.repo != p7.ROOT:
            raise BackendError('SPARK hardware repository mismatch')
        cmd.append('--hardware')
    cmd += ['demo-file', path] if path else ['demo']
    directory = studio.repo / 'results' / ('hardware' if studio.mode == 'hardware' else 'verification') / 'p8'
    directory.mkdir(parents=True, exist_ok=True)
    logpath = directory / ('spark_' + studio.mode + '_' + datetime.now().strftime('%Y%m%d_%H%M%S_%f') + '.log')
    with logpath.open('x', encoding='utf-8') as log:
        try:
            result = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    encoding='utf-8', errors='replace', check=False, shell=False)
            output, rc = result.stdout, result.returncode
        except OSError as exc:
            output, rc = 'Launch failed: ' + type(exc).__name__, 1
        log.write(output + '\nExit status: ' + str(rc) + '\n')
    ids = re.findall(r'^PASS (S\d\d) ', output, re.M)
    marker = f'PASS P7 SPARK OUTER DEMO 8/8 mode={studio.mode} inner_spark_verify=NOT_EXECUTED'
    ok = rc == 0 and ids == [f'S{i:02d}' for i in range(1, 9)] and marker in output.splitlines()
    return ok, logpath, output, rc


class Window(p7.Window):
    """Reuse P7 callbacks/services; new shell, status history and telemetry cards."""
    def __init__(self, root, studio, *, test_only=False):
        self.tk, self.ttk, self.dialog, self.messagebox = tk, ttk, filedialog, messagebox
        self.root, self.studio, self.test_only = root, studio, test_only
        self.busy = False
        self.events, self.fault_events = queue.Queue(), queue.Queue()
        self.controls, self.pages, self.nav = [], {}, {}
        self.page_shells, self.page_canvases, self.action_bars = {}, {}, {}
        self.last_status, self.operation = 'READY', 'Session'
        self.history = []
        self.metrics = None
        root.geometry('1250x820'); root.minsize(1000, 680)
        root.configure(bg=BG); root.protocol('WM_DELETE_WINDOW', self.close)
        self.styles()
        shell = ttk.Frame(root, padding=14); shell.pack(fill='both', expand=True)
        side = ttk.Frame(shell, style='Card.TFrame', padding=14); side.pack(side='left', fill='y', padx=(0,14))
        self.label(side, 'CROSS', 'Brand.TLabel').pack(anchor='w')
        self.label(side, 'SECURITY STUDIO / R02', 'Muted.TLabel').pack(anchor='w', pady=(0,24))
        for name in PAGES:
            b = ttk.Button(side, text=name, style='Nav.TButton', command=lambda n=name: self.show(n))
            b.pack(fill='x', pady=3); self.nav[name] = b
        ttk.Separator(side).pack(fill='x', pady=20)
        self.label(side, 'CYCLONE IV E', 'Muted.TLabel').pack(anchor='w')
        self.label(side, 'DE2-115 / 50 MHz', 'Card.TLabel').pack(anchor='w')
        self.label(side, 'Research prototype', 'Muted.TLabel').pack(side='bottom', anchor='w')
        main = ttk.Frame(shell); main.pack(side='left', fill='both', expand=True)
        header = ttk.Frame(main); header.pack(fill='x')
        self.page_title = tk.StringVar(value='Overview')
        ttk.Label(header, textvariable=self.page_title, style='Title.TLabel').pack(side='left')
        self.button(header, 'Switch MOCK / FPGA', self.switch_mode).pack(side='right')
        self.notice = tk.Label(main, anchor='w', padx=10, pady=7, font=('Segoe UI',10,'bold'))
        self.notice.pack(fill='x', pady=(8,8))
        self.status = tk.StringVar(value='READY')
        self.status_label = tk.Label(main, textvariable=self.status, anchor='w', bg=PANEL, fg=ACCENT,
                                     font=('Segoe UI',12,'bold'), padx=10, pady=7)
        self.status_label.pack(fill='x')
        # Pack results before the expanding page area to keep it visible on smaller screens.
        dock = ttk.Frame(main, style='Card.TFrame', padding=10); dock.pack(side='bottom', fill='x', pady=(10,0))
        self.label(dock, 'RESULT / DETAILS', 'Muted.TLabel').pack(anchor='w')
        self.result = self.textbox(dock, height=4, readonly=True)
        self.body = ttk.Frame(main); self.body.pack(fill='both', expand=True, pady=(10,0))
        self.body.rowconfigure(0, weight=1); self.body.columnconfigure(0, weight=1)
        for name in PAGES:
            self.make_page(name)
        self.key = tk.StringVar(value='demo01'); self.public = tk.StringVar()
        self.output = tk.StringVar(); self.signature = tk.StringVar()
        self.key_location = tk.StringVar(value=str(studio.directory))
        self.spark_path = tk.StringVar()
        self.build_overview(); self.build_keys(); self.build_sign(); self.build_verify()
        self.build_vectors(); self.build_faults(); self.build_spark(); self.build_history()
        self.update_mode(); self.show('Overview'); root.after(50, self.poll)

    def make_page(self, name):
        # A fixed action footer is independent of the scrollable form.
        outer = ttk.Frame(self.body, style='Card.TFrame')
        outer.grid(row=0, column=0, sticky='nsew')
        self.page_shells[name] = outer
        if name in ('Sign Data', 'Verify Data'):
            footer = ttk.Frame(outer, style='Card.TFrame', padding=(16, 7, 16, 10))
            footer.pack(side='bottom', fill='x')
            self.action_bars[name] = footer
            ttk.Separator(outer).pack(side='bottom', fill='x', padx=16)
        viewport = ttk.Frame(outer, style='Card.TFrame')
        viewport.pack(fill='both', expand=True)
        canvas = tk.Canvas(viewport, bg=PANEL, highlightthickness=0, bd=0,
                           width=1, height=1, yscrollincrement=20)
        bar = ttk.Scrollbar(viewport, orient='vertical', command=canvas.yview)
        canvas.configure(yscrollcommand=bar.set)
        bar.pack(side='right', fill='y')
        canvas.pack(side='left', fill='both', expand=True)
        page = ttk.Frame(canvas, style='Card.TFrame', padding=16)
        item = canvas.create_window(0, 0, window=page, anchor='nw')
        self.pages[name], self.page_canvases[name] = page, canvas

        def resize(_event=None):
            width, height = max(1, canvas.winfo_width()), max(1, canvas.winfo_height())
            # Preserve natural content height; expand tables on larger screens.
            desired = max(height, page.winfo_reqheight())
            canvas.itemconfigure(item, width=width, height=desired)
            canvas.configure(scrollregion=(0, 0, width, desired))
        canvas.bind('<Configure>', resize)
        page.bind('<Configure>', resize)
        def wheel(event):
            delta = getattr(event, 'delta', 0)
            direction = (-1 if delta > 0 else 1) if delta else (-1 if event.num == 4 else 1)
            canvas.yview_scroll(direction * 3, 'units')
            return 'break'
        # Do not override the native scrolling of Text, Treeview, or Combobox.
        for widget in (canvas, page):
            widget.bind('<MouseWheel>', wheel)
            widget.bind('<Button-4>', wheel)
            widget.bind('<Button-5>', wheel)

    def styles(self):
        s = ttk.Style(self.root); s.theme_use('clam')
        s.configure('.', font=('Segoe UI', 10), background=BG, foreground=FG, bordercolor=EDGE,
                    fieldbackground=FIELD, troughcolor=FIELD, lightcolor=EDGE, darkcolor=EDGE,
                    selectbackground='#286c68', selectforeground=FG)
        for name, opts in {
            'TFrame':dict(background=BG), 'Card.TFrame':dict(background=PANEL),
            'TLabel':dict(background=PANEL,foreground=FG), 'Card.TLabel':dict(background=PANEL,foreground=FG),
            'Muted.TLabel':dict(background=PANEL,foreground=MUTED,font=('Segoe UI',9)),
            'Brand.TLabel':dict(background=PANEL,foreground=ACCENT,font=('Segoe UI',25,'bold')),
            'Title.TLabel':dict(background=BG,foreground=FG,font=('Segoe UI',23,'bold')),
            'Section.TLabel':dict(background=PANEL,foreground=FG,font=('Segoe UI',15,'bold')),
            'Metric.TLabel':dict(background=PANEL,foreground=ACCENT,font=('Segoe UI',19,'bold')),
            'TButton':dict(background='#286c68',foreground=FG,padding=(12,7),relief='flat'),
            'Nav.TButton':dict(background=PANEL,foreground=MUTED,anchor='w',padding=(10,9)),
            'Selected.Nav.TButton':dict(background='#245952',foreground='#e6fff9',anchor='w',padding=(10,9)),
            'TEntry':dict(fieldbackground=FIELD,foreground=FG,insertcolor=FG,padding=5),
            'TCombobox':dict(fieldbackground=FIELD,foreground=FG,arrowcolor=FG,padding=4),
            'TRadiobutton':dict(background=PANEL,foreground=FG),
            'Treeview':dict(background=FIELD,fieldbackground=FIELD,foreground=FG,rowheight=26),
            'Treeview.Heading':dict(background='#25364d',foreground=FG,font=('Segoe UI',10,'bold')),
            'Horizontal.TProgressbar':dict(background=ACCENT,troughcolor=FIELD),
        }.items(): s.configure(name, **opts)
        for name in ('TButton','Nav.TButton','Selected.Nav.TButton'):
            s.map(name,background=[('disabled','#253145'),('active','#327d75')],foreground=[('disabled','#8190a5')])
        s.map('TCombobox',fieldbackground=[('readonly',FIELD),('disabled',PANEL)],foreground=[('disabled',MUTED),('readonly',FG)])
        s.map('TRadiobutton',background=[('active',PANEL)],foreground=[('disabled',MUTED)])
        self.root.option_add('*TCombobox*Listbox.background', FIELD)
        self.root.option_add('*TCombobox*Listbox.foreground', FG)

    def label(self, parent, text, style='Card.TLabel', wrap=0):
        return ttk.Label(parent,text=text,style=style,wraplength=wrap,justify='left')

    def section(self, page, title, subtitle):
        self.label(page,title,'Section.TLabel').pack(anchor='w')
        self.label(page,subtitle,'Muted.TLabel',760).pack(anchor='w',pady=(4,14))

    def textbox(self, parent, height=4, readonly=False):
        row = ttk.Frame(parent,style='Card.TFrame'); row.pack(fill='x',pady=4)
        t = tk.Text(row,height=height,wrap='word',bg=FIELD,fg=FG,insertbackground=FG,
                    selectbackground='#286c68',relief='flat',padx=8,pady=6,font=('Consolas',10),
                    highlightthickness=1,highlightbackground=EDGE,highlightcolor=ACCENT)
        bar = ttk.Scrollbar(row,orient='vertical',command=t.yview); t.configure(yscrollcommand=bar.set)
        bar.pack(side='right',fill='y'); t.pack(side='left',fill='both',expand=True)
        if readonly: t.configure(state='disabled')
        else: self.track(t)
        return t

    def entry_row(self, parent, title, var, browse=None):
        row = ttk.Frame(parent,style='Card.TFrame'); row.pack(fill='x',pady=4)
        ttk.Label(row,text=title,width=21).pack(side='left')
        self.track(ttk.Entry(row,textvariable=var)).pack(side='left',fill='x',expand=True)
        if browse: self.button(row,'Browse...',browse).pack(side='left',padx=(6,0))

    def input_panel(self, parent):
        kind, path = tk.StringVar(value='text'), tk.StringVar()
        row = ttk.Frame(parent,style='Card.TFrame'); row.pack(anchor='w',pady=4)
        for name, value in [('Text (UTF-8)','text'),('File / image / PDF','file')]:
            self.track(ttk.Radiobutton(row,text=name,value=value,variable=kind)).pack(side='left',padx=(0,16))
        t = self.textbox(parent,height=4)
        self.entry_row(parent,'Input file',path,lambda:self.browse(path,kind=kind))
        return kind,t,path

    def show(self, name):
        self.page_shells[name].tkraise(); self.page_title.set(name)
        for n,b in self.nav.items(): b.configure(style='Selected.Nav.TButton' if n==name else 'Nav.TButton')

    def build_overview(self):
        p=self.pages['Overview']; self.section(p,'Post-quantum signature workstation','CROSS RSDPG-1-fast | Profile 9 | DE2-115 target')
        grid=ttk.Frame(p,style='Card.TFrame'); grid.pack(fill='x')
        self.metric_vars={}
        for i,(key,title,value) in enumerate([('mode','Execution mode','MOCK'),('cycles','FPGA cycles','N/A'),('core','Core time (ms)','N/A'),('host','Host time (ms)','N/A')]):
            grid.columnconfigure(i,weight=1,uniform='metric')
            card=ttk.Frame(grid,style='Card.TFrame',padding=8,relief='solid',borderwidth=1); card.grid(row=0,column=i,sticky='nsew',padx=3)
            self.label(card,title,'Muted.TLabel').pack(anchor='w'); v=tk.StringVar(value=value); self.metric_vars[key]=v
            ttk.Label(card,textvariable=v,style='Metric.TLabel').pack(anchor='w',pady=8)
        self.metric_note=tk.StringVar(value='No measured FPGA transaction in this session.')
        ttk.Label(p,textvariable=self.metric_note,style='Muted.TLabel',wraplength=740).pack(anchor='w',pady=(8,16))
        self.label(p,'Board dashboard / R02 target','Section.TLabel').pack(anchor='w')
        self.label(p,'LEDG: heartbeat, operation, result  |  HEX: final cycle count  |  LCD: profile and status','Card.TLabel',740).pack(anchor='w',pady=6)
        self.label(p,'No live board telemetry. FPGA mode is an explicit choice, not proof of connection or loaded bitstream. R02 physical acceptance is pending.','Muted.TLabel',740).pack(anchor='w',pady=(0,12))
        self.label(p,'Quick actions','Section.TLabel').pack(anchor='w')
        row=ttk.Frame(p,style='Card.TFrame'); row.pack(anchor='w',pady=8)
        for name in ('Key Management','Sign Data','Verify Data'):
            ttk.Button(row,text=name,command=lambda n=name:self.show(n)).pack(side='left',padx=(0,6))

    def build_keys(self):
        p=self.pages['Key Management']; self.section(p,'Create a managed key pair','Keys are stored outside Git; raw and unencrypted. Use trusted local storage.')
        self.entry_row(p,'Key name',self.key); self.button(p,'Generate and save keys',self.generate).pack(anchor='w',pady=8)
        self.label(p,'Managed key directory','Muted.TLabel').pack(anchor='w',pady=(16,3))
        ttk.Label(p,textvariable=self.key_location,wraplength=740).pack(anchor='w')
        self.label(p,'Secret key: 32 B  |  Public key: 54 B\nAn existing name is never overwritten. Mock and FPGA keys are separated. Windows ACLs are not managed by this app.','Muted.TLabel',740).pack(anchor='w',pady=12)

    def build_sign(self):
        p=self.pages['Sign Data']; self.section(p,'Sign and export','SHA-256 domain-separated preparation of exact input bytes; detached signature, original unchanged.')
        self.entry_row(p,'Managed key name',self.key); self.sign_input=self.input_panel(p)
        self.entry_row(p,'Save signature',self.output,lambda:self.browse(self.output,True))
        self.sign_run = self.button(self.action_bars['Sign Data'],'Sign, self-verify and save',self.sign)
        self.sign_run.pack(anchor='w')
        self.label(p,'Self-verification is a second FPGA operation. Final board HEX may show Verify, not Sign.','Muted.TLabel',740).pack(anchor='w')

    def build_verify(self):
        p=self.pages['Verify Data']; self.section(p,'Verify detached signature','Verify current bytes against an independently trusted public key. Fingerprint matching is not identity proof.')
        self.verify_input=self.input_panel(p)
        self.entry_row(p,'Public key',self.public,lambda:self.browse(self.public))
        self.button(p,'Use managed public key',self.use_public).pack(anchor='w')
        self.entry_row(p,'Detached signature',self.signature,lambda:self.browse(self.signature))
        self.verify_run = self.button(self.action_bars['Verify Data'],'Verify current data',self.verify)
        self.verify_run.pack(anchor='w')

    def build_vectors(self):
        p=self.pages['Reference Vectors']; self.section(p,'Reference regression / FPGA only','Original P6 host and vector validator; ten R01-compatible cases. No mock vector PASS.')
        self.cid=tk.StringVar(value='18'); self.variant=tk.StringVar(value='valid')
        row=ttk.Frame(p,style='Card.TFrame'); row.pack(anchor='w',pady=8)
        self.label(row,'Case ID').pack(side='left'); self.case_box=self.track(ttk.Combobox(row,textvariable=self.cid,values=tuple(map(str,p7.R01_CASES)),width=8,state='readonly')); self.case_box.pack(side='left',padx=8)
        self.label(row,'Variant').pack(side='left'); self.variant_box=self.track(ttk.Combobox(row,textvariable=self.variant,values=('valid','quick','all'),width=10,state='readonly')); self.variant_box.pack(side='left',padx=8)
        self.vector_run=self.button(p,'Run selected case on FPGA',lambda:self.vector('case')); self.vector_run.pack(anchor='w',pady=6)
        self.smoke_run=self.button(p,'Run P6 smoke on FPGA',lambda:self.vector('smoke')); self.smoke_run.pack(anchor='w',pady=6)
        self.label(p,'valid: KeyGen, Sign, Verify | quick: one mutation per target | all: ten negative variants. Raw logs: results/hardware/p7/.','Muted.TLabel',740).pack(anchor='w',pady=10)

    def make_table(self, parent, cols, titles, widths, height=6):
        row=ttk.Frame(parent,style='Card.TFrame'); row.pack(fill='both',expand=True)
        t=ttk.Treeview(row,columns=cols,show='headings',height=height)
        for c,title,w in zip(cols,titles,widths): t.heading(c,text=title); t.column(c,width=w,minwidth=38,stretch=c in ('fault','status','operation'))
        t.tag_configure('pass',foreground=GREEN); t.tag_configure('fail',foreground=RED)
        bar=ttk.Scrollbar(row,orient='vertical',command=t.yview); t.configure(yscrollcommand=bar.set); bar.pack(side='right',fill='y'); t.pack(side='left',fill='both',expand=True)
        return t

    def build_faults(self):
        p=self.pages['Fault Laboratory']; self.section(p,'Application mutation lab / F01–F17','Fresh ephemeral keys. 1 B–8 MiB. Replay and re-sign are ACCEPT controls, not security failures.')
        self.fault_input=self.input_panel(p); self.fault_input[1].configure(height=2)
        row=ttk.Frame(p,style='Card.TFrame'); row.pack(fill='x',pady=4)
        self.fault_run=self.button(row,'Run F01–F17',self.fault); self.fault_run.pack(side='left')
        self.fault_progress=tk.StringVar(value='0/17 completed'); ttk.Label(row,textvariable=self.fault_progress).pack(side='left',padx=10)
        self.fault_bar=ttk.Progressbar(row,maximum=CASE_COUNT); self.fault_bar.pack(side='left',fill='x',expand=True)
        self.fault_table=self.make_table(p,('id','fault','expected','actual','layer','test'),('ID','Fault / control','Expected','Actual','Layer','Test'),(45,225,105,105,85,55))

    def build_spark(self):
        p=self.pages['SPARK Attestation']; self.section(p,'Outer attestation protection / S01–S08','P7 outer signature and verifier-local freshness only. No inner SPARK proof verification, no network or TPM.')
        self.entry_row(p,'Optional report file',self.spark_path,lambda:self.browse(self.spark_path))
        self.button(p,'Run synthetic report demo',lambda:self.run_spark('')).pack(anchor='w',pady=7)
        self.button(p,'Run selected report demo',lambda:self.run_spark(self.spark_path.get(),required=True)).pack(anchor='w',pady=7)
        self.label(p,'Tests: report/signature mutation, nonce mismatch, truncation, original, replay, old session, fresh session. Uses fresh temporary keys. Logs contain status and timing, not report content.','Muted.TLabel',740).pack(anchor='w',pady=10)

    def build_history(self):
        p=self.pages['Session History']; self.section(p,'Session audit trail','Status-only history in memory. No private keys, input text, digests or file paths. Not a persistent audit log.')
        self.history_table=self.make_table(p,('time','mode','operation','status'),('Local time','Mode','Operation','Status'),(95,85,155,285),10)

    def set_metrics(self, name, metrics):
        if self.studio.mode!='hardware' or self.test_only or metrics is None:
            self.metrics=None
            for k in ('cycles','core','host'): self.metric_vars[k].set('N/A')
            self.metric_note.set('No measured FPGA transaction for this result.')
            return
        self.metrics=metrics; self.metric_vars['cycles'].set(f'{metrics.cycles:,}'); self.metric_vars['core'].set(f'{metrics.core_ms:.6f}'); self.metric_vars['host'].set(str(metrics.host_ms))
        self.metric_note.set('Last reported FPGA operation: '+name+' | host includes transport and core; not a live board reading.')

    def update_mode(self):
        mock=self.studio.mode=='mock'; self.root.title('CROSS Security Studio R02 | '+self.studio.mode.upper())
        self.notice.configure(text=('MOCK ONLY / NOT CROSS / NO SECURITY / NO FPGA' if mock else 'FPGA MODE / R02 target / No auto-detection or mock fallback'),bg='#553c21' if mock else '#1b4644',fg=AMBER if mock else ACCENT)
        if self.test_only: self.notice.configure(text='UI SELFTEST ONLY / NO HARDWARE')
        self.metric_vars['mode'].set('MOCK' if mock else 'FPGA')
        self.key_location.set(str(self.studio.directory))
        for b in (self.vector_run,self.smoke_run): b.configure(state='disabled' if mock else 'normal')
        for b in (self.case_box,self.variant_box): b.configure(state='disabled' if mock else 'readonly')

    def report(self,status,details):
        super().report(status,details)
        color=RED if any(x in status for x in ('ERROR','FAIL','INVALID','REJECT','MISMATCH')) else AMBER if status=='BUSY' or status.startswith('MOCK') else GREEN
        self.status_label.configure(fg=color)
        record=(datetime.now().strftime('%H:%M:%S'),self.studio.mode.upper(),self.operation,status)
        self.history.append(record); self.history_table.insert('','end',values=record)
        self.history_table.see(self.history_table.get_children()[-1])

    def switch_mode(self):
        before=self.studio.mode
        if self.busy: return
        self.operation='Mode switch'
        super().switch_mode()
        if before!=self.studio.mode:
            self.spark_path.set(''); self.set_metrics('',None)

    def start(self,action,args,callback,*,on_start=None):
        if self.busy: return
        if self.studio.mode=='hardware' and not self.messagebox.askyesno('Exclusive FPGA access','Confirm correct R02 SOF is loaded, board is connected, and no other program is using JTAG. Start operation?',parent=self.root): return
        if on_start is not None: on_start()
        self.operation = {'generate':'KeyGen','sign':'Sign + self-verify','verify':'Verify',
                          'run_vector':'Reference vectors','run_fault_lab':'Fault laboratory',
                          'spark_demo':'SPARK outer demo'}.get(getattr(action, '__name__', ''), self.page_title.get())
        self.set_metrics('',None); self.busy=True
        for c in self.controls: c.configure(state='disabled')
        self.report('BUSY','Host operation in progress. No live FPGA state is inferred. Wait for completion before starting another.')
        def work():
            try: self.events.put((callback,action(*args),None))
            except Exception as exc: self.events.put((callback,None,exc))
        threading.Thread(target=work,daemon=True).start()

    def generated(self,value): self.set_metrics('KeyGen',value[2]); super().generated(value)
    def signed(self,value): self.set_metrics('Self-Verify after Sign',value[2]); super().signed(value)
    def verified(self,value): self.set_metrics('Verify',value[1].metrics); super().verified(value)

    def run_spark(self,path,required=False):
        if required and not path:
            self.report('INPUT / STORAGE ERROR','Select a report file.'); return
        self.start(spark_demo,(self.studio,path),self.spark_done)

    def spark_done(self,value):
        ok,path,output,rc=value
        self.report(self.studio.mode.upper()+' SPARK OUTER '+('PASS' if ok else 'FAIL'),f'Exit: {rc} | Log: {path}\n'+output)


def ui_selftest():
    from unittest.mock import patch
    with tempfile.TemporaryDirectory(prefix='cross-p8-ui-') as d:
        base=Path(d); root=tk.Tk(); app=Window(root,p7.Studio(key_root=base/'keys',repo=base/'repo'),test_only=True)
        def check(condition):
            if not condition: raise AssertionError('P8 UI check failed')
        def wait(status):
            deadline=time.monotonic()+25
            while app.busy and time.monotonic()<deadline: root.update(); time.sleep(.01)
            check(not app.busy and app.last_status==status)
        try:
            root.update()
            for page in PAGES: app.show(page); root.update(); check(app.page_title.get()==page)
            check(str(app.vector_run.cget('state'))=='disabled' and not app.studio.key_root.exists()); print('PASS U01 navigation and safe startup')
            app.show('Key Management'); app.generate(); wait('KEYS SAVED'); check(app.public.get()); print('PASS U02 mock key generation')
            app.show('Sign Data'); app.output.set(str(base/'sample.mock.crosssig')); app.sign_input[1].insert('1.0','Hello FPGA'); app.sign(); check(app.busy); wait('MOCK SIGNATURE SAVED'); print('PASS U03 text sign and self-verify')
            app.show('Verify Data'); app.verify_input[1].insert('1.0','Hello FPGA'); app.verify(); wait('MOCK VALID'); app.verify_input[1].insert('end','!'); app.verify(); wait('MOCK INVALID'); print('PASS U04 text valid/invalid')
            data=base/'file.bin'; data.write_bytes(b'file\x00'); app.sign_input[0].set('file'); app.sign_input[2].set(str(data)); app.output.set(str(base/'file.mock.crosssig')); app.sign(); wait('MOCK SIGNATURE SAVED'); app.verify_input[0].set('file'); app.verify_input[2].set(str(data)); app.verify(); wait('MOCK VALID'); data.write_bytes(b'changed'); app.verify(); wait('MOCK INVALID'); print('PASS U05 file mutation')
            app.signature.set(str(base/'missing.mock.crosssig')); app.verify(); wait('INPUT / STORAGE ERROR'); print('PASS U06 input error recovery')
            app.show('Fault Laboratory'); app.fault_input[1].insert('1.0','Hello FPGA'); app.fault(); wait('MOCK FAULT PASS'); check(len(app.fault_table.get_children())==17); print('PASS U07 fault lab 17/17 mock')
            app.show('SPARK Attestation'); app.run_spark(''); wait('MOCK SPARK OUTER PASS'); print('PASS U08 SPARK outer 8/8 mock')
            with patch.object(app.messagebox,'askyesno',return_value=True):
                app.switch_mode(); check(app.studio.mode=='hardware' and not app.signature.get() and str(app.vector_run.cget('state'))=='normal')
                with patch.object(app.studio.backend,'keygen',side_effect=BackendError('injected transport failure')): app.generate(); wait('SYSTEM ERROR')
                check(app.studio.mode=='hardware'); print('PASS U09 explicit FPGA mode and injected transport error; no fallback')
                with patch.object(p7,'run_vector',return_value=(True,base/'fixture.log','PASS P6 CASE 18',0,'fixture')): app.vector('case'); wait('FPGA VECTOR PASS')
                app.switch_mode()
            print('PASS U10 vector callback fixture and mode reset')
            check(all(app.metric_vars[k].get()=='N/A' for k in ('cycles','core','host')) and len(app.history)==len(app.history_table.get_children()))
            check(all(len(r)==4 and 'Hello FPGA' not in str(r) for r in app.history)); print('PASS U11 no mock FPGA metrics; status-only history')
            # Check geometry, not just callbacks, at compact and high-DPI sizes.
            original_scaling = float(root.tk.call('tk', 'scaling'))
            for scaling in (original_scaling, 1.67, 2.0):
                root.tk.call('tk', 'scaling', scaling)
                for size in ('1050x780', '1250x820', '1536x864'):
                    root.geometry(size)
                    for name, action in (('Sign Data', app.sign_run), ('Verify Data', app.verify_run)):
                        app.show(name); root.update()
                        check(action.winfo_ismapped())
                        y = action.winfo_rooty()
                        check(action.winfo_height() >= action.winfo_reqheight())
                        check(y >= app.body.winfo_rooty() and y + action.winfo_height() <= app.body.winfo_rooty() + app.body.winfo_height())
                        check(y + action.winfo_height() <= app.result.winfo_rooty())
                        canvas = app.page_canvases[name]
                        canvas.yview_moveto(1); root.update()
                        check(action.winfo_rooty() == y)
                        canvas.yview_moveto(0)
            root.tk.call('tk', 'scaling', original_scaling)
            print('PASS U12 Sign/Verify fixed action visibility and scroll geometry')
        finally: root.destroy()
    print('PASS P8B GUI UI SELFTEST 12/12 (MOCK + FIXTURE ONLY)')


def main():
    parser=argparse.ArgumentParser(description=__doc__); g=parser.add_mutually_exclusive_group()
    g.add_argument('--hardware',action='store_true'); g.add_argument('--ui-selftest',action='store_true')
    args=parser.parse_args()
    try:
        if args.ui_selftest: ui_selftest()
        else:
            root=tk.Tk(); Window(root,p7.Studio('hardware' if args.hardware else 'mock')); root.mainloop()
        return 0
    except Exception as exc:
        print('FAIL P8 GUI: '+type(exc).__name__+': '+str(exc),file=sys.stderr); return 1

if __name__=='__main__': sys.exit(main())
