onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider {System & Control}
add wave -noupdate /tb_common_prog/clk
add wave -noupdate /tb_common_prog/rst_n
add wave -noupdate /tb_common_prog/u_dut/u_control_fsm/state_reg
add wave -noupdate /tb_common_prog/halted

add wave -noupdate -divider {Architectural State & IR}
add wave -noupdate -radix hexadecimal /tb_common_prog/pc_out
add wave -noupdate -radix hexadecimal /tb_common_prog/u_dut/ir_word
add wave -noupdate -radix hexadecimal /tb_common_prog/ac_out
add wave -noupdate /tb_common_prog/z_out

add wave -noupdate -divider {Memory Write Interface}
add wave -noupdate /tb_common_prog/u_dut/mem_we
add wave -noupdate -radix hexadecimal /tb_common_prog/u_dut/mem_addr
add wave -noupdate -radix hexadecimal /tb_common_prog/u_dut/mem_wdata_byte
add wave -noupdate -radix hexadecimal /tb_common_prog/u_dut/mem_rdata_word

add wave -noupdate -divider {Loop & Branch Verification}
add wave -noupdate -radix unsigned /tb_common_prog/loop_iter_cnt
add wave -noupdate -radix unsigned /tb_common_prog/jz_not_taken_cnt
add wave -noupdate -radix unsigned /tb_common_prog/jz_taken_cnt

add wave -noupdate -divider {Output Memory Locations F0..F4}
add wave -noupdate -radix hexadecimal {/tb_common_prog/u_dut/u_memory/ram(240)}
add wave -noupdate -radix hexadecimal {/tb_common_prog/u_dut/u_memory/ram(241)}
add wave -noupdate -radix hexadecimal {/tb_common_prog/u_dut/u_memory/ram(242)}
add wave -noupdate -radix hexadecimal {/tb_common_prog/u_dut/u_memory/ram(243)}
add wave -noupdate -radix hexadecimal {/tb_common_prog/u_dut/u_memory/ram(244)}

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 260
configure wave -valuecolwidth 90
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
