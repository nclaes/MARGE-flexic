# make sim   simulate every scenario (Icarus Verilog >= 11); each must print PASS
# make lint  Verilator lint of both builds
SCENARIOS := rec100_556 allrec det_556 det_allrec
SRC := rtl/quantiser.v rtl/ring_buffer.v rtl/window_capture.v rtl/onehot.v rtl/packetiser.v rtl/flexic_if.v rtl/rpeak_detector.v rtl/preproc_top.v
build = $(if $(filter det_%,$(1)),detector,annotation)

.PHONY: sim lint clean $(addprefix sim-,$(SCENARIOS))
sim: $(addprefix sim-,$(SCENARIOS))

$(addprefix sim-,$(SCENARIOS)): sim-%:
	iverilog -g2005 -Wall -Wno-timescale -I params/$(call build,$*) -I tb/vectors/$* \
	  -o tb/vectors/$*/tb.vvp $(SRC) tb/tb_preproc_system.v tb/flexic_bfm.v
	cd tb/vectors/$* && vvp -n tb.vvp | tee sim.log
	@grep -q '^PASS' tb/vectors/$*/sim.log || (echo "sim-$* FAILED"; exit 1)

lint:
	for b in annotation detector; do \
	  verilator --lint-only -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -Wno-WIDTHEXPAND \
	    --language 1364-2005 --top-module preproc_top -Iparams/$$b $(SRC) || exit 1; done
	@echo "lint: OK"

clean:
	rm -f tb/vectors/*/tb.vvp tb/vectors/*/*.vcd tb/vectors/*/sim.log
