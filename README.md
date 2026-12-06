# Audio Source Separation for Post-Disaster Communication

A MATLAB study of classical DSP techniques for recovering distress speech from an earthquake-noise background.

> **Scope:** this is a *controlled, single-channel speech-enhancement experiment*, not blind source separation. The earthquake recording is available as a reference, so the noise component is known to the algorithms. The results show how each technique performs under that favourable condition, not how it would perform on unseen real-world disaster audio.

## Motivation

In a disaster, a distress message is often buried under structural noise, alarms, machinery or crowd activity. Before a listener or a speech-recognition system can use the message, the speech has to be recovered. This project was my attempt at a small piece of research: how do standard DSP methods compare on this problem, and where do they fail?

## Approach

A distress call is mixed with an earthquake recording to create a deliberately hard, negative-SNR input:

```
x(t) = s(t) + α·n(t)        α = 0.5
```

| Parameter | Value |
|---|---|
| Distress audio | `distress_call_final.mp3` (48 kHz) |
| Earthquake audio | `earthquake_sound.wav` (44.1 kHz) |
| Processing sample rate | 44.1 kHz (speech resampled), mono |
| Earthquake segment | Starting at ≈10 s (a stronger, more representative section) |
| Earthquake strength (α) | 0.5 |
| Wavelet | Symlet-4 (`sym4`), decomposition level 6 |
| Metric | Input / output SNR, and SNR improvement |

**Methods compared**

1. **Wavelet denoising** (baseline): multi-resolution analysis using `wdenoise`.
2. **Spectral subtraction**: `|Ŝ(f)| = max(|X(f)| − |N(f)|, 0)`, reconstructed with the mixed-signal phase.
3. **Wiener filtering**: frequency-dependent gain `G(f) = Ps(f) / [Ps(f) + Pn(f)]`, with speech power estimated as mixed power minus noise power.

**Evaluation:** because the mixture is built from known components, input SNR comes from the known speech and earthquake parts. Output SNR compares the processed result against the known speech after best-fit amplitude scaling.

## Results

| Method | Input SNR (dB) | Output SNR (dB) | Improvement (dB) |
|---|---|---|---|
| Wavelet denoising | −4.65 | −4.68 | −0.03 |
| Spectral subtraction | −4.65 | 11.95 | +16.59 |
| Wiener filtering | −4.65 | **12.50** | **+17.14** |

All three methods are evaluated against the same speech and noise references, so the input SNR is identical.

**Observations**
- Wavelet denoising gave almost no improvement. The earthquake background is broadband and overlaps the speech, so scale-based denoising is ineffective.
- Spectral subtraction gave a large improvement (+16.59 dB) by estimating and removing the noise spectrum.
- Wiener filtering gave the strongest result (+17.14 dB), but only about 0.5 dB ahead of spectral subtraction. Both frequency-domain methods benefit from having the exact noise reference, so the gap between them is small.
- Both methods operate on a single global FFT with a known noise reference, so these numbers are best-case results.

### Result figures (input on top, output below)

### Mixed Signal
![Mixed signal](images/mixed_signal.png)

### Wavelet Denoising 
![Wavelet denoising](images/Wavelet_Result.png)

### Spectral Subtraction
![Spectral subtraction](images/Spectral_Subtraction_Result.png)

### Weiner Filtering
![Wiener filtering](images/Wiener_Result.png)


### Audio samples

Download or play these from the [`audio/`](audio/) folder:

- [Mixed disaster audio](audio/Mixed_Disaster_Audio.wav): the input used by every method
- [Wavelet denoising output](audio/Wavelet_Denoised_Distress_Call.wav)
- [Spectral subtraction output](audio/Spectral_Subtraction_Output.wav)
- [Wiener filter output](audio/Wiener_Filter_Output.wav)

## Repository structure

```
├── code/
│   ├── signal_mixing.m           % Stage 1: creates Mixed_Disaster_Audio.wav
│   ├── wavelet_denoising.m       % wavelet baseline (also rebuilds the mixture internally)
│   ├── spectral_subtraction.m
│   └── wiener_filter.m
├── audio/                        % source recordings, mixed input and the three processed outputs
├── images/                       % result figures (.png)
└── docs/
    └── Project_Report.pdf        % full project report
```

## How to run

Requires MATLAB with the Signal Processing Toolbox (`resample`) and Wavelet Toolbox (`wdenoise`).

1. Put `distress_call_final.mp3` and `earthquake_sound.wav` (both provided in `audio/`) in the same folder as the scripts.
2. Run `signal_mixing.m` (Stage 1). It mixes the distress call with the earthquake segment and saves `Mixed_Disaster_Audio.wav`, which the spectral-subtraction and Wiener scripts load.
3. Run `wavelet_denoising.m`, `spectral_subtraction.m` and `wiener_filter.m`. Each saves its output `.wav` and prints SNR results.

`signal_mixing.m` uses the same preprocessing as the other scripts (mono conversion, resampling the 48 kHz distress call to 44.1 kHz), so `Mixed_Disaster_Audio.wav` is built from `distress_call_final.mp3` and matches the mixture used by the wavelet, spectral-subtraction and Wiener scripts.

## Limitations

- Controlled single-channel mixture with a **known** noise reference, so not a blind separation system.
- Only one distress recording and one earthquake segment at one noise strength.
- Evaluation is SNR-based; intelligibility and perceptual quality (artefacts, spectral distortion) are not measured.

## Future work

- Multiple recordings, earthquake segments and noise strengths
- Other noise types: alarms, machinery, crowd and structural sounds
- Blind or semi-blind source separation and real-time processing
- Additional metrics: MSE, segmental SNR, speech-intelligibility measures

## Author

Kriselle Thomas · S5 ECE (Beta) · DSP project
