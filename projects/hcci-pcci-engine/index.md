---
layout: project
title: HCCI to PCCI transition in a compression-ignition engine
summary: Heat-release, efficiency and knock analysis of n-heptane combustion in a modified BUKH engine, moving from homogeneous (HCCI) to partially premixed (PCCI) operation by changing the injection timing.
card: Heat-release maps, efficiency and knock spectra across the HCCI–PCCI transition of an n-heptane engine.
context: DTU · 41346 Internal Combustion Engines, Experimental Methods and Data Processing
date_label: June 2026
team: Pair project with Max Hardwicke
tools: [MATLAB, Heat release, Signal processing, FFT]
order: 9
cover: images/cover-hcci-engine-v2.jpg
math: true
category: combustion
key_result: "The best work and efficiency lie in a window of moderate stratification, with an indicated efficiency above 0.5 at λ = 6."
---


## Problem

Homogeneous-charge compression ignition (HCCI) can combine high efficiency with low NOx and soot, but it has no direct trigger: the mixture ignites when chemistry allows it. Injecting the fuel later makes the charge more stratified (PCCI) and gives back some control over the combustion phasing. The lab looked at what this transition does to the heat release, to the work and efficiency, and to knock.

## Setup and data processing

- **Engine**: a modified two-cylinder BUKH diesel engine. One cylinder runs as a normal diesel to keep the engine turning; the other is the test cylinder, fuelled with direct-injected n-heptane (compression ratio 18.5).
- **Test matrix**: 900, 1200 and 1700 rpm; $$\lambda$$ = 4 and 6; injection timing from 360 to −20 CAD before TDC; intake pressure 1.2 bar.
- **Processing**: cylinder pressure at 0.1 CAD resolution, low-pass filtered and TDC-corrected; relative heat release computed by subtracting the motored trace; IMEP of the test cylinder from the torque difference with the motored diesel cylinder; knock isolated as the difference between the raw and the filtered pressure and analysed with an FFT.

<figure>
  <img src="images/setup-hcci-v2.jpg" alt="Modified two-cylinder BUKH engine on the test bench, with dynamometer and instrumentation">
  <figcaption>The modified BUKH engine on the test bench.</figcaption>
</figure>

## Results

**Heat release.** For early injection, from about 350 to 100 CAD before TDC, the charge is effectively homogeneous and the heat release sits in the same place whatever the injection timing. Closer to TDC the charge becomes stratified and the injection timing starts to control the combustion phasing. At $$\lambda$$ = 4 a weak low-temperature (cool-flame) stage is visible before the main heat release.

<figure>
  <img src="images/hcci-hrr-map-n900-l4.png" alt="Map of heat release rate against crank angle and injection timing at 900 rpm and lambda 4">
  <figcaption>Relative heat-release rate against crank angle and injection timing, 900 rpm, λ = 4.</figcaption>
</figure>

At high speed and lean mixture the homogeneous region burns weakly and late, and robust combustion appears only in the partially premixed window around 50–80 CAD before TDC, where local stratification makes up for the short time available for chemistry.

<figure>
  <img src="images/hcci-hrr-map-n1700-l6.png" alt="Map of heat release rate at 1700 rpm and lambda 6, with weak combustion for early injection">
  <figcaption>The same map at 1700 rpm, λ = 6: the most dilute and fastest case.</figcaption>
</figure>

**Work and efficiency.** The best IMEP and efficiency are found neither at the most homogeneous condition nor at the latest injection, but in an intermediate window of moderate stratification. The leaner mixture gives less work but a higher peak indicated efficiency, above 0.5.

<figure>
  <img src="images/hcci-imep-l4.png" alt="Torque-based IMEP against injection timing for three engine speeds at lambda 4">
  <figcaption>Torque-based IMEP against injection timing at λ = 4.</figcaption>
</figure>

<figure>
  <img src="images/hcci-eta-l6.png" alt="Indicated efficiency against injection timing for three engine speeds at lambda 6">
  <figcaption>Indicated efficiency against injection timing at λ = 6.</figcaption>
</figure>

**Knock.** The high-frequency pressure ringing appears during the steep pressure rise. Its dominant frequencies lie above the filter cut-off and, at 900 and 1200 rpm, close to the acoustic modes predicted from the piston-bowl diameter, which points to the bowl shaping the acoustic response.

<figure>
  <img src="images/hcci-knock-pressure.png" alt="Pressure trace of a knocking cycle with the filtered trace and the isolated knock signal">
  <figcaption>A knocking cycle at 900 rpm: raw and low-pass filtered pressure, and the isolated knock signal.</figcaption>
</figure>

## My role

I wrote the first version of the data-processing code, which Max Hardwicke then reviewed, and in the report the sections on work and efficiency and on knock, and the appendices.

## Limitations

One fuel (n-heptane) and two air–fuel ratios. The link between the knock frequencies and the acoustic modes of the piston bowl rests on a simple estimate, not on a measurement.

## What I learned

How much can be read from cylinder pressure alone: heat-release maps, torque-based work and the high-frequency content of a single knocking cycle.

<p class="note">Pair project with Max Hardwicke, DTU course 41346. Measurements from the DTU engine laboratory; raw data are not published. Photos taken by us in the laboratory.</p>
