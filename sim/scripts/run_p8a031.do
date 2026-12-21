# Run from the dedicated build directory after vlog.
onerror {quit -code 1}
run -all
if {[examine -radix unsigned sim:/tb_cross_p8_bin2bcd/passed] != 18} {
    puts "FAIL P8A031 acceptance counter"
    quit -code 1
}
quit -code 0
