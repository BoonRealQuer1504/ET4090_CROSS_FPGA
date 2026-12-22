onerror {quit -code 1}
run -all
if {[examine -radix unsigned sim:/tb_cross_p8_hex7seg/passed] != 66} {
    puts "FAIL P8A032 acceptance counter"
    quit -code 1
}
quit -code 0
