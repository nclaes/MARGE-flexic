# FlexIC ECG preprocessing RTL

Part of [MARGE-flexic](../README.md).

Verilog-2005 RTL of the digital preprocessing between an ECG ADC and the Coalesced Tsetlin Machine FlexIC. For each
heartbeat it cuts the 100-sample window around the R peak, assigns every sample to one of 4 amplitude
bins, one-hot encodes the window and sends it to the FlexIC's 8 input pins as 56 bytes, with the
chip's start / reset / finish handshake. The classifier itself is not included.

The same sources give two builds, selected by `params.vh`:

| Build | R-peak trigger | Parameters |
|---|---|---|
| annotation | `trig` input pin (the paper takes R peaks from the MIT-BIH annotations) | `params/annotation/params.vh` |
| detector | on-chip R-peak detector; `trig` is ignored | `params/detector/params.vh` |

## Files

| Path | Contents |
|---|---|
| `rtl/preproc_top.v` | top level |
| `rtl/quantiser.v` | 3 constant thresholds [909, 963, 1000]; a sample's bin is the number of thresholds it is `>=` |
| `rtl/ring_buffer.v` | last 128 samples as 2-bit bin indices (flip-flop array) |
| `rtl/window_capture.v` | queue of R-peak addresses; reads out a window once its last sample has arrived |
| `rtl/onehot.v`, `rtl/packetiser.v` | bin index to one-hot; 2 samples per byte, zero padding |
| `rtl/flexic_if.v` | FlexIC pins: `din`, `start`, `flexic_rst_n` out; `finish`, `result` in |
| `rtl/rpeak_detector.v` | R-peak detector (detector build only) |
| `params/<build>/params.vh` | every parameter (`` `FP_*``) |
| `tb/` | self-checking testbench, behavioural FlexIC pin model, MIT-BIH-derived vectors |

## Operation

- **Every sample** (360 Hz): the sample is binned and written to the buffer; in the detector build the
  detector also updates. These stages run continuously.
- **Every beat**: the window [p − 50, p + 49] around R peak p is read out as 56 bytes on consecutive
  clocks (400 feature bits + 48 zero bits = 7 packets of 64 bits). The FlexIC answers at
  cycle 64; the interface is free again 71 cycles after the first byte, well within one sample period
  (556 clocks at 200 kHz).
- **R-peak detector**: moving average, slope, envelope and an adaptive threshold, a forward search interval after
  Xiao et al. (EDSSC 2017, doi:10.1109/edssc.2017.8126486) and a look-back estimate of the peak. It learns for
  2 s after reset. It uses only additions, subtractions, shifts and comparisons; its few products are by
  small constants (shift-and-add), so there are **no multipliers**.

## Synthesis

- Top `preproc_top`; sources in `rtl/`; include path `params/<build>`.
- One clock (`clk`, 200 kHz in the paper's flow); synchronous active-low `rst_n`. No memories, macros, latches
  or `initial` blocks: plain standard cells only.
- Detector build: the detector's registers load once per sample, 16 clocks after `sample_en`, so the paths
  among them are multicycle: `set_multicycle_path -setup 16 -hold 15`.

Flip-flops (counted from the RTL):

| Block | annotation | detector |
|---|---|---|
| ring buffer (samples + write pointer) | 256 + 7 | 256 + 7 |
| window capture | 32 | 33 |
| FlexIC interface | 24 | 24 |
| R-peak detector | – | 274 |
| **total** | **319** | **594** |

Both builds also have 3 11-bit comparators in the quantiser. The detector's flip-flops by register:

| Detector register | Flip-flops |
|---|---|
| MA delay line | 88 |
| difference delay line | 28 |
| MA sum | 14 |
| envelope | 14 |
| baseline integrator | 22 |
| peak level + search max | 28 |
| fiducial peak-hold + age | 21 |
| state counter | 10 |
| RR average + since-counter | 22 |
| state + have_beat | 3 |
| multicycle control | 24 |

## Simulation

```sh
make sim    # Icarus Verilog >= 11; every scenario must print PASS
make lint   # optional, Verilator
```

The testbench streams MIT-BIH samples into `preproc_top` and compares every change of the interface signals,
cycle by cycle, with a trace from a bit-exact Python model of the design. `tb/flexic_bfm.v` reproduces the FlexIC's
pin timing only; its `result` is a placeholder (parity of the received bits), not a classification.

| Scenario | Build | Stimulus | Datapoints completed |
|---|---|---|---|
| `rec100_556` | annotation | record 100, first 60 s, 200 kHz design point (556 clocks/sample) | 74 |
| `allrec` | annotation | random 1500-sample segment of every record (48), reset between segments, one reset mid-beat; 40 clocks/sample | 238 |
| `det_556` | detector | detector triggers, record 208 (frequent PVCs), first 60 s, 200 kHz design point (556 clocks/sample) | 101 |
| `det_allrec` | detector | detector triggers, random 4000-sample segment of every record (48), reset between segments (re-learning), one reset mid-beat; 40 clocks/sample | 543 |

## Data

`tb/vectors/` is derived from the MIT-BIH Arrhythmia Database (PhysioNet, ODC Attribution License v1.0): Moody GB,
Mark RG, IEEE Eng Med Biol 20(3):45-50 (2001); Goldberger AL et al., Circulation 101(23):e215-e220 (2000).
