# MARGE-flexic

Code for the paper "Megahertz-Class Logic-Driven Arrhythmia Classification on Flexible Substrates"
(npj Flexible Electronics).

| Folder | Contents |
|---|---|
| [`classifier/`](classifier/) | RTL of the fabricated CTM classifier FlexIC (Design 1) and its testbench |
| [`preprocessing/`](preprocessing/) | RTL of the ECG preprocessing that feeds the classifier, and its testbench |

## Quick start

```sh
make -C preprocessing sim   # Icarus Verilog >= 11
make -C classifier sim      # Verilator >= 5
```

## Dataset and C code

The dataset and the C code are available on request from adrian@literal-labs.ai.

## Data

The test vectors are derived from the MIT-BIH Arrhythmia Database. Please cite it as [PhysioNet](https://physionet.org/content/mitdb/) requests.

## Licence

MIT, see [LICENSE](LICENSE).
