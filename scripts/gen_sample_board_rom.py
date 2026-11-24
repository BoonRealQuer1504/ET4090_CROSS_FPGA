from pathlib import Path

folder = Path("tb/sampling/vectors")

def read_hex(name):
    return [
        int(x, 16)
        for x in (folder / name).read_text().split()
    ]

messages = read_hex("sample_unit_messages.hex")
samples = read_hex("sample_unit_expected.hex")
rejects = read_hex("sample_unit_rejects.hex")

assert len(messages) == 24
assert len(samples) == 192
assert len(rejects) == 6

for case in range(6):
    q = (7, 127, 509)[case % 3]
    assert all(
        0 <= x < q
        for x in samples[case*32:(case+1)*32]
    )

lines = [
    "module cross_sample_test_rom (",
    "    input wire [2:0] vector_id,",
    "    input wire [1:0] byte_idx,",
    "    input wire [4:0] sample_idx,",
    "    output reg [7:0] message_byte,",
    "    output reg [8:0] expected_sample,",
    "    output reg [15:0] expected_rejects",
    ");",
    "",
    "always @(*) begin",
    "    case ({vector_id, byte_idx})",
]

for i, value in enumerate(messages):
    lines.append(
        f"        5'd{i}: message_byte = 8'h{value:02x};"
    )

lines += [
    "        default: message_byte = 8'd0;",
    "    endcase",
    "end",
    "",
    "always @(*) begin",
    "    case ({vector_id, sample_idx})",
]

for i, value in enumerate(samples):
    lines.append(
        f"        8'd{i}: expected_sample = 9'd{value};"
    )

lines += [
    "        default: expected_sample = 9'd0;",
    "    endcase",
    "end",
    "",
    "always @(*) begin",
    "    case (vector_id)",
]

for i, value in enumerate(rejects):
    lines.append(
        f"        3'd{i}: expected_rejects = 16'd{value};"
    )

lines += [
    "        default: expected_rejects = 16'd0;",
    "    endcase",
    "end",
    "endmodule",
]

out = Path("rtl/board/cross_sample_test_rom.v")
out.write_text("\n".join(lines) + "\n", encoding="ascii")

print("PASS: 24 message bytes.")
print("PASS: 192 expected samples.")
print("PASS: 6 expected rejection counts.")
print("Created:", out)
