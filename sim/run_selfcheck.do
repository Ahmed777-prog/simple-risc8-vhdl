do sim/compile.do
vsim -voptargs=+acc work.tb_unit_modules
run -all
vsim -voptargs=+acc work.tb_selfcheck
run -all
