onerror {quit -code 1}
run -all
if {[examine -radix unsigned sim:/tb_cross_p8_hex_display/passed] != 21} {
    puts "FAIL P8A033 acceptance counter"
    quit -code 1
}
quit -code 0
