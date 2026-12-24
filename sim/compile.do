if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

vcom -2008 rtl/risc8_pkg.vhd
vcom -2008 rtl/alu.vhd
vcom -2008 rtl/decoder.vhd
vcom -2008 rtl/memory.vhd
vcom -2008 rtl/datapath_regs.vhd
vcom -2008 rtl/control_fsm.vhd
vcom -2008 rtl/simple_risc8.vhd

vcom -2008 tb/tb_unit_modules.vhd
vcom -2008 tb/tb_common_prog.vhd
vcom -2008 tb/tb_selfcheck.vhd
