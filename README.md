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

## Not included

- The ModelMill platform and the C code of the trained models (Literal Labs, available on request).
- Synthesis and implementation scripts and PDK files.
- The MIT-BIH records: see [PhysioNet](https://physionet.org/content/mitdb/).

## Data

The test vectors are derived from the MIT-BIH Arrhythmia Database. Please cite it as PhysioNet requests.

## Licence

MIT, see [LICENSE](LICENSE).
