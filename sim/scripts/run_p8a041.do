onerror {quit -code 1}
run -all
if {[examine -radix unsigned sim:/tb_cross_p8_lcd_writer/passed] != 12} {
    puts "FAIL P8A041 acceptance counter"
    quit -code 1
}
quit -code 0
