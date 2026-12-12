# Classifier RTL

SystemVerilog of the fabricated Coalesced Tsetlin Machine (CTM) FlexIC (Design 1): 20 clauses, two classes
(normal vs arrhythmic heartbeat) and 8-bit signed clause weights. The model was trained with Literal Labs' ModelMill and the
RTL was generated with [MATADOR](https://github.com/nclaes/matador).

Top module: `wrap_tm` (`rtl/wrap_tm.sv`). Ports: `clk`, `rst`, `start`, `din[7:0]` in; `finish`, `last_out`,
`HCB_done`, `adder_en`, `result` out. A 400-bit one-hot input, zero-padded to 448 bits, is sent as 56 bytes on `din`.

## Simulation

```sh
make sim    # Verilator >= 5; must print SELF-CHECK PASS
make lint
```

`tb/testbench.sv` sends 128 encoded heartbeats (`tb/8bits7168.mem`) and checks each result against
`tb/predictions128.txt`.
