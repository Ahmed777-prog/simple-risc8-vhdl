do sim/compile.do
vsim -voptargs=+acc work.tb_common_prog
if {![batch_mode]} {
    do sim/wave_common.do
}
run -all
if {![batch_mode]} {
    wave zoom full
}
