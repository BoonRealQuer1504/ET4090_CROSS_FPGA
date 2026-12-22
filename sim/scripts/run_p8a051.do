onerror {quit -code 1}
run -all
if {[examine -radix unsigned sim:/tb_cross_p8_dashboard/passed] != 13} {
    puts "FAIL P8A051 acceptance counter"
    quit -code 1
}
quit -code 0
