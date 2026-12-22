onerror {quit -code 1}
run -all
if {[examine -radix unsigned sim:/tb_cross_p8_ctrl_dashboard/passed] != 14} {
    puts "FAIL P8A052 acceptance counter"
    quit -code 1
}
quit -code 0
