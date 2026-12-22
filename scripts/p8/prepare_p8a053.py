#!/usr/bin/env python3
"""P8A.5.3: derive R02 board top and Quartus project from frozen R01.
No compilation or programming. No modification of R01. Requires Python 3.
"""
import argparse
import csv
import hashlib
import io
import re
import subprocess
from pathlib import Path

TAG = 'p7-r01-hardware-pass'
COMMIT = 'd27099e90941db8ca22b7a881aa49f18744560ca'
OLD = 'cross_p6_board_top'
NEW = 'cross_p8_board_top'
OLD_DIR = Path('quartus/board') / OLD
NEW_DIR = Path('quartus/board') / NEW
OLD_TOP = Path('rtl/board/p6') / (OLD + '.v')
NEW_TOP = Path('rtl/board/p8') / (NEW + '.v')
P8 = ['cross_p8_ctrl', 'cross_p8_led_status', 'cross_p8_bin2bcd',
      'cross_p8_hex7seg', 'cross_p8_hex_display', 'cross_p8_lcd_writer',
      'cross_p8_lcd_text', 'cross_p8_lcd_status', 'cross_p8_dashboard']
LOGS = {
    'p8a02_r01': 'P8A02 LED STATUS 20/20',
    'p8a031_r01': 'P8A031 BIN2BCD 18/18',
    'p8a032_r01': 'P8A032 HEX7SEG 66/66',
    'p8a033_r01': 'P8A033 HEX DISPLAY 21/21',
    'p8a041_r01': 'P8A041 LCD WRITER 12/12',
    'p8a042_r01': 'P8A042 LCD TEXT 12/12',
    'p8a043_r01': 'P8A043 LCD STATUS 18/18',
    'p8a051_fix01': 'P8A051 DASHBOARD 13/13',
    'p8a052_r01': 'P8A052 CTRL DASHBOARD 14/14',
}

def require(condition, message):
    if not condition:
        raise SystemExit('FAIL: ' + message)


def git(*args):
    return subprocess.check_output(['git', *args], text=True, encoding='utf-8')


def frozen(path):
    text = git('show', f'{TAG}:{path.as_posix()}')
    require(path.is_file() and path.read_text(encoding='utf-8') == text,
            f'R01 source changed or missing: {path}')
    return text


def replace_once(text, old, new):
    require(text.count(old) == 1, f'expected exactly one occurrence: {old}')
    return text.replace(old, new, 1)


def make_top(text):
    text = replace_once(text, 'module cross_p6_board_top(', 'module cross_p8_board_top(')
    text = replace_once(text, 'output wire [3:0] LEDR,',
        'output wire [3:0] LEDR,\n output wire [8:0] LEDG,\n'
        ' output wire [6:0] HEX0,HEX1,HEX2,HEX3,HEX4,HEX5,HEX6,HEX7,\n'
        ' output wire [7:0] LCD_DATA,\n output wire LCD_RS,LCD_EN,LCD_RW,LCD_ON,\n ')
    text = replace_once(text, 'wire active,finished,failed,accepted;',
        'wire active,finished,failed,accepted;\n wire [31:0] telemetry_cycles;')
    text = replace_once(text, 'cross_p6_ctrl ctrl(', 'cross_p8_ctrl ctrl(')
    text = replace_once(text, '.accepted(accepted));',
        '.accepted(accepted),.telemetry_cycles(telemetry_cycles));')
    text = replace_once(text, 'endmodule', ''' // Read-only dashboard; no feedback to the core, JTAG or SRAM.
 cross_p8_dashboard dashboard (
  .clk(clk),.rst_n(rst_n),.start(start),.opcode(opcode),.profile(profile),
  .active(active),.finished(finished),.failed(failed),.accepted(accepted),
  .cycles(telemetry_cycles),.ledg(LEDG),
  .hex_n({HEX7,HEX6,HEX5,HEX4,HEX3,HEX2,HEX1,HEX0}),
  .lcd_data(LCD_DATA),.lcd_rs(LCD_RS),.lcd_en(LCD_EN),
  .lcd_rw(LCD_RW),.lcd_on(LCD_ON));
endmodule''')
    return text


def pin_rows():
    rows = []
    def add(signal, pin, supply, standard):
        rows.append((signal, 'PIN_' + pin, supply, standard))
    for i, p in enumerate('E21 E22 E25 E24 H21 G20 G22 G21 F17'.split()):
        add(f'LEDG[{i}]', p, 'fixed 2.5 V', '2.5 V')
    hex_pins = ['G18 F22 E17 L26 L25 J22 H22', 'M24 Y22 W21 W22 W25 U23 U24',
                'AA25 AA26 Y25 W26 Y26 W27 W28', 'V21 U21 AB20 AA21 AD24 AF23 Y19',
                'AB19 AA19 AG21 AH21 AE19 AF19 AE18', 'AD18 AC18 AB18 AH19 AG19 AF18 AH18',
                'AA17 AB16 AA16 AB17 AB15 AA15 AC17', 'AD17 AE17 AG17 AH17 AF17 AG18 AA14']
    for d, pins in enumerate(hex_pins):
        for i, p in enumerate(pins.split()):
            if d == 0 and i < 3: supply, standard = 'fixed 2.5 V', '2.5 V'
            elif d == 7 and i == 6: supply, standard = 'fixed 3.3 V', '3.3-V LVTTL'
            elif d < 3 or (d == 3 and i < 2): supply, standard = 'JP7 (5-6)', '2.5 V'
            else: supply, standard = 'JP6 (7-8)', '3.3-V LVTTL'
            add(f'HEX{d}[{i}]', p, supply, standard)
    for i, p in enumerate('L3 L1 L2 K7 K1 K2 M3 M5'.split()):
        add(f'LCD_DATA[{i}]', p, 'fixed 3.3 V', '3.3-V LVTTL')
    for s, p in [('LCD_EN','L4'),('LCD_RW','M1'),('LCD_RS','M2'),('LCD_ON','L5')]:
        add(s, p, 'fixed 3.3 V', '3.3-V LVTTL')
    require(len(rows) == 77, 'wrong new pin count')
    return rows


def make_qsf(old, rows):
    qsf = replace_once(old, f'TOP_LEVEL_ENTITY {OLD}', f'TOP_LEVEL_ENTITY {NEW}')
    qsf = replace_once(qsf, f'SDC_FILE {OLD}.sdc', f'SDC_FILE {NEW}.sdc')
    qsf = replace_once(qsf, '../../../rtl/board/p6/cross_p6_board_top.v',
                       '../../../rtl/board/p8/cross_p8_board_top.v')
    qsf = replace_once(qsf, '../../../rtl/board/p6/cross_p6_ctrl.v',
                       '../../../rtl/board/p8/cross_p8_ctrl.v')
    qsf += '\n# R02 display sources\n'
    for mod in P8[1:]:
        qsf += f'set_global_assignment -name VERILOG_FILE ../../../rtl/board/p8/{mod}.v\n'
    qsf += '\n# R02 display pins: JP6=7-8 (3.3 V); JP7=5-6 (2.5 V)\n'
    for signal, pin, supply, standard in rows:
        qsf += f'set_location_assignment {pin} -to {signal}\n'
        qsf += f'set_instance_assignment -name IO_STANDARD "{standard}" -to {signal}\n'
    loc = re.findall(r'^set_location_assignment\s+(PIN_\w+)\s+-to\s+(\S+)\s*$', qsf, re.M)
    ios = re.findall(r'^set_instance_assignment -name IO_STANDARD "([^"]+)" -to (\S+)\s*$', qsf, re.M)
    require(len(loc) == 124 and len({x[0] for x in loc}) == 124 and
            len({x[1] for x in loc}) == 124, 'duplicate/missing pin or signal')
    require(len(ios) == 124 and {x[1] for x in ios} == {x[1] for x in loc},
            'missing/duplicate I/O standard')
    srcs = sources(qsf)
    require(len(srcs) == 64 and len(set(srcs)) == 64, 'unexpected source count')
    return qsf


def sources(qsf):
    return [p.strip('"') for p in re.findall(r'^set_global_assignment -name VERILOG_FILE (.+)$', qsf, re.M)]


def write_new(path, text):
    if path.exists():
        require(path.is_file() and path.read_text(encoding='utf-8') == text,
                f'will not overwrite changed file {path}')
        print('UNCHANGED', path)
    else:
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('x', encoding='utf-8', newline='\n') as out:
            out.write(text)
        print('CREATED', path)


def check_logs():
    for name, marker in LOGS.items():
        p = Path('results/evidence/p8') / (name + '.log')
        require(p.is_file(), f'log missing: {p}')
        text = p.read_text(encoding='utf-8-sig')
        require(re.search(r'^# PASS ' + re.escape(marker) + r'\s*$', text, re.M)
                and text.strip().endswith('Exit status: 0')
                and not re.search(r'\*\* (Fatal|Error)', text)
                and not re.search(r'Errors:\s*[1-9]', text), f'log acceptance: {p}')
        print('PASS log', name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--jp6', choices=['7-8'], help='only after physical confirmation')
    parser.add_argument('--jp7', choices=['5-6'], help='only after physical confirmation')
    args = parser.parse_args()
    require(bool(args.jp6) == bool(args.jp7), 'confirm both jumpers together')
    require(git('branch', '--show-current').strip() == 'p8-r02', 'must be on p8-r02')
    require(git('rev-parse', f'{TAG}^{{commit}}').strip() == COMMIT, 'wrong baseline')
    subprocess.run(['git','merge-base','--is-ancestor',COMMIT,'HEAD'], check=True)
    # All tracked frozen RTL files, including .vh, must remain unchanged.
    paths = git('ls-tree','-r','--name-only',TAG,'rtl').splitlines()
    for p in paths:
        if Path(p).suffix.lower() in ('.v','.sv','.vh','.svh'):
            frozen(Path(p))
    old_top = frozen(OLD_TOP)
    old_qsf = frozen(OLD_DIR / (OLD + '.qsf'))
    old_sdc = frozen(OLD_DIR / (OLD + '.sdc'))
    for mod in P8:
        p = Path('rtl/board/p8') / (mod + '.v')
        require(p.is_file(), f'missing {p}')
        print('SHA256', hashlib.sha256(p.read_bytes()).hexdigest(), p)
    old_ctrl = frozen(Path('rtl/board/p6/cross_p6_ctrl.v'))
    expected = replace_once(old_ctrl, 'module cross_p6_ctrl(', 'module cross_p8_ctrl(')
    expected = replace_once(expected, 'output reg active,finished,failed,accepted);',
                            'output reg active,finished,failed,accepted,\n output wire [31:0] telemetry_cycles);')
    expected = replace_once(expected, 'reg [31:0] cycles,pack; reg length_fault;',
                            'reg [31:0] cycles,pack; reg length_fault;\n assign telemetry_cycles=cycles;')
    require(expected.rstrip('\n') == Path('rtl/board/p8/cross_p8_ctrl.v').read_text().rstrip('\n'),
            'R02 controller differs beyond telemetry')
    check_logs()
    top = make_top(old_top)
    rows = pin_rows()
    qsf = make_qsf(old_qsf, rows)
    for src in sources(qsf):
        p = (NEW_DIR / src).resolve()
        require(p == NEW_TOP.resolve() or p.is_file(), f'QSF source missing: {p}')
    out = io.StringIO(newline='')
    w = csv.writer(out, lineterminator='\n')
    w.writerow(['signal','pin','supply','io_standard_IF_default_jumpers_confirmed'])
    w.writerows(rows)
    write_new(NEW_TOP, top)
    write_new(Path('results/evidence/p8/p8a053_pin_plan.csv'), out.getvalue())
    print('PASS R01 frozen RTL unchanged; R02 telemetry-only controller')
    print('PASS static pin audit: 47 existing + 77 new = 124 unique pins')
    print('PASS static source audit: 64 unique Verilog files')
    if not args.jp6:
        print('PENDING physical JP6/JP7 confirmation; no Quartus project generated')
        return
    write_new(NEW_DIR / (NEW + '.qsf'), qsf)
    write_new(NEW_DIR / (NEW + '.qpf'), f'PROJECT_REVISION = "{NEW}"\n')
    write_new(NEW_DIR / (NEW + '.sdc'), old_sdc)
    print('PASS P8A053 PROJECT GENERATED (operator confirmed JP6 7-8; JP7 5-6)')
    print('NOT COMPILED; timing sign-off and hardware acceptance pending')

if __name__ == '__main__':
    main()
