# make sim   build and run the self-checking testbench (Verilator >= 5); must print SELF-CHECK PASS
# make lint  Verilator lint of the design
SRC := $(addprefix rtl/,wrap_tm.sv tm_infer.sv HCB_top.sv TM_Hard_Coded_Clause_Blocks.sv new_adder.sv hard_coded_weight.sv TM_argmax.sv)

.PHONY: sim lint clean
sim:
	verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style --top-module tm_tb -Mdir tb/obj_dir $(SRC) tb/testbench.sv
	cd tb && ./obj_dir/Vtm_tb | tee sim.log
	@grep -q 'SELF-CHECK PASS' tb/sim.log || (echo "sim FAILED"; exit 1)

lint:
	verilator --lint-only -Wno-fatal --top-module wrap_tm $(SRC)
	@echo "lint: OK"

clean:
	rm -rf tb/obj_dir tb/sim.log tb/*.vcd
