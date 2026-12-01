---
layout: project
title: Spark-ignition engine on petrol, ethanol and methanol
summary: Laboratory tests on a single-cylinder spark-ignition engine run on petrol, ethanol and methanol, analysed from cylinder pressure, fuel flow and exhaust measurements to see how compression ratio, ignition timing, air–fuel ratio and load affect performance, efficiency and emissions.
card: Engine-test campaign and pressure-based analysis showing why alcohol fuels tolerate higher compression and run more efficiently.
context: DTU · 41346 Internal Combustion Engines, Experimental Methods and Data Processing
date_label: June 2026
team: Pair project with Max Hardwicke
tools: [MATLAB, Cylinder-pressure analysis, Heat release, Exhaust emissions]
order: 8
cover: images/cover-si-engine-v2.jpg
math: true
category: combustion
key_result: "The alcohol fuels ran up to a compression ratio of 12 against 8 for petrol, with methanol reaching an indicated efficiency above 0.40."
---


## Problem

The engine control unit of a spark-ignition engine sets a few parameters that decide how well the fuel is used and what leaves the exhaust. The aim of this lab was to measure their effect for three fuels, petrol, ethanol and methanol, on the same engine: compression ratio, ignition timing, air–fuel ratio $$\lambda$$ and load (intake pressure).

## Setup and data processing

- **Engine**: four-stroke, single-cylinder spark-ignition research engine with variable compression ratio (bore 82.6 mm, stroke 114.3 mm), run at a constant 1100 rpm with the fuel supplied through the intake manifold.
- **Test matrix**: compression ratio raised step by step up to knock (5–8 for petrol, 7–12 for the alcohols); ignition timing from −40 to 0 CAD; $$\lambda$$ from rich to the lean limit; intake pressure from 1.2 bar down to unstable operation; plus a motoring run.
- **Processing**: a MATLAB pipeline builds a database of all operating points from the raw cylinder pressure, fuel, torque and exhaust data. It corrects the pressure trace, computes IMEP, BMEP, indicated and brake efficiency and the apparent heat release, closes the energy balance and converts the exhaust measurements into brake-specific emissions.

<figure>
  <img src="images/setup-si.jpg" alt="Control panel of the single-cylinder spark-ignition test engine with gauges and switches">
  <figcaption>Control panel of the test engine in the DTU laboratory.</figcaption>
</figure>

## Results

**Compression ratio.** All performance indicators rise with compression ratio. The alcohols resist knock better, so they could run up to a compression ratio of 12 against 8 for petrol, and methanol reached the highest indicated efficiency, above 0.40.

<figure>
  <img src="images/si-compression-ratio-py.png" alt="BMEP, IMEP, brake and indicated efficiency against compression ratio for petrol, ethanol and methanol">
  <figcaption>BMEP, IMEP, brake efficiency and indicated efficiency against compression ratio for the three fuels.</figcaption>
</figure>

**Ignition timing.** Work output and efficiency peak at an intermediate spark advance, around −10 to −20 CAD. Igniting too early makes the piston compress burning gas; igniting too late wastes the expansion stroke.

<figure>
  <img src="images/si-ignition-timing-py.png" alt="BMEP, IMEP, brake and indicated efficiency against ignition timing for the three fuels">
  <figcaption>Performance against ignition timing: the best work output lies between the two extremes.</figcaption>
</figure>

**Air–fuel ratio.** Leaning the mixture lowers the work per cycle for all fuels. Brake efficiency is highest at slightly lean conditions and then falls as combustion slows down; ethanol and methanol keep a good efficiency over a wider range of $$\lambda$$ than petrol.

<figure>
  <img src="images/si-lambda-performance-py.png" alt="BMEP, IMEP, brake and indicated efficiency against lambda for the three fuels">
  <figcaption>Performance against the air–fuel equivalence ratio λ.</figcaption>
</figure>

The emissions show the same trade-off: rich mixtures give high CO, the NO peak sits at slightly lean conditions, and very lean operation reduces NO but increases incomplete-combustion products such as unburned fuel.

<figure>
  <img src="images/si-lambda-emissions-py.png" alt="Brake-specific fuel slip, CO, NO, NO2, CH2O and exhaust temperature against lambda">
  <figcaption>Brake-specific emissions and exhaust temperature against λ.</figcaption>
</figure>

**Load.** Raising the intake pressure increases the trapped mass, so BMEP and efficiency grow, while the losses take a smaller share of the fuel energy.

<figure>
  <img src="images/si-load-py.png" alt="BMEP, IMEP, brake and indicated efficiency against load for the three fuels">
  <figcaption>Performance against load for the three fuels.</figcaption>
</figure>

## My role

I wrote the first version of the data-processing code, which Max Hardwicke then reviewed, and in the report the sections on the air–fuel ratio and on load, and the appendices.

## Limitations

Tests at a single engine speed of 1100 rpm. The apparent heat release is sensitive to noise in the pressure trace, so the conclusions rest mainly on integral quantities such as IMEP, efficiency and emissions.

## What I learned

How to go from raw test-bench signals to engine indicators that can be trusted: aligning and correcting pressure traces, separating indicated and brake quantities, and checking each result against an energy balance before interpreting it.

<p class="note">Pair project with Max Hardwicke, DTU course 41346. Measurements from the DTU engine laboratory; raw data are not published. Photos taken by us in the laboratory.</p>
