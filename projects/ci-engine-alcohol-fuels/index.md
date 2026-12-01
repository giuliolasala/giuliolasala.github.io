---
layout: project
title: Diesel engine on GTL, ethanol and methanol fuels
summary: Injection-timing and air–fuel ratio sweeps on a single-cylinder direct-injection CI engine run on GTL and on ethanol- and methanol-based fuels, analysed for heat release, load, efficiency and NOx.
card: "Injection timing and λ sweeps on a direct-injection CI engine: heat release, efficiency and the NOx trade-off for three fuels."
context: DTU · 41346 Internal Combustion Engines, Experimental Methods and Data Processing
date_label: June 2026
team: Pair project with Max Hardwicke
tools: [MATLAB, Cylinder-pressure analysis, Heat release, NOx emissions]
order: 10
cover: images/cover-ci-engine.jpg
math: true
category: combustion
key_result: "Retarding the injection trades work for NOx; lean operation lowers NOx in the exhaust but raises brake-specific NOx up to about 24 g/kWh."
---


## Problem

Alcohol fuels can replace diesel in compression-ignition engines if their poor ignition quality is helped with an ignition improver. The lab compared three fuels in the same engine: GTL, a diesel-like reference, and ED90 and MD90, 90% ethanol or methanol with 10% ignition improver. For each fuel the injection timing and the air–fuel ratio were varied to see how they change combustion, work, efficiency and NOx.

## Setup and data processing

- **Engine**: single-cylinder, four-stroke, direct-injection CI engine at 1500 rpm, compression ratio 21.5, about 346 cm³, with an electronically controlled unit-pump injector.
- **Test matrix**: intake at 1.6 bar and 80 °C; injection timing −15, −10 and −5 CAD before TDC; $$\lambda$$ = 1.5, 2, 3 and 4.
- **Processing**: the actual injection timing is taken from the measured injection pressure, the actual $$\lambda$$ from a carbon balance on the exhaust CO₂, and the net apparent heat release by subtracting the motored trace. IMEP and indicated efficiency come from the pressure cycle, BMEP and brake efficiency from brake power and fuel flow, and NOx is converted to brake-specific values in g/kWh.

<figure>
  <img src="images/setup-ci.jpg" alt="Single-cylinder direct-injection diesel engine in the test cell with exhaust and fuel lines">
  <figcaption>The single-cylinder CI engine in the DTU test cell.</figcaption>
</figure>

## Results

**Injection timing.** Retarding the injection moves the heat release later, into the expansion stroke. For GTL, with its short ignition delay, the heat release follows the injection almost one to one; the alcohol fuels burn over a longer interval.

<figure>
  <img src="images/ci-ahrr-gtl.png" alt="Net apparent heat release rate and injection pressure for GTL at three injection timings and three lambda values">
  <figcaption>Net apparent heat-release rate and injection pressure for GTL at three injection timings.</figcaption>
</figure>

Later combustion means lower peak temperatures and less NOx, but also less work. Injection timing is therefore a direct trade-off between efficiency and NOx.

<figure>
  <img src="images/ci-imep-timing.png" alt="IMEP against actual injection timing for the three fuels and several lambda values">
  <figcaption>IMEP against actual injection timing.</figcaption>
</figure>

<figure>
  <img src="images/ci-nox-timing.png" alt="NOx concentration against actual injection timing, falling as injection is retarded">
  <figcaption>NOx concentration against actual injection timing: retarding the injection reduces NOx for all fuels.</figcaption>
</figure>

**Air–fuel ratio.** Leaning the mixture cuts the fuel energy per cycle: IMEP falls from about 900–1000 kPa at the richest points to 300–400 kPa at the leanest, and brake efficiency drops because the fixed mechanical losses weigh more at low load.

<figure>
  <img src="images/ci-imep-lambda.png" alt="IMEP against actual lambda, decreasing for all fuels as the mixture becomes leaner">
  <figcaption>IMEP against the actual air–fuel equivalence ratio λ.</figcaption>
</figure>

The main lesson of the λ sweep is that NOx concentration and brake-specific NOx do not tell the same story. With leaner mixtures the NOx concentration changes non-monotonically and depends on the fuel, but the brake work shrinks much faster, so BSNOx rises with λ, up to about 24 g/kWh for GTL. The alcohol fuels stay lower.

<figure>
  <img src="images/ci-bsnox-lambda.png" alt="Brake-specific NOx against actual lambda, rising with lambda and highest for GTL">
  <figcaption>Brake-specific NOx against λ: lean operation looks clean in the exhaust but not per unit of useful work.</figcaption>
</figure>

## My role

I wrote the first version of the data-processing code, which Max Hardwicke then reviewed, and in the report the section on the air–fuel ratio and the appendices.

## Limitations

One engine speed and one intake condition; among the emissions only NOx was analysed, and λ is reconstructed from a carbon balance on the exhaust.

## What I learned

Concentrations and brake-specific emissions can tell opposite stories: judging an operating strategy needs both, normalised by the useful work.

<p class="note">Pair project with Max Hardwicke, DTU course 41346. Measurements from the DTU engine laboratory; raw data are not published. Photos taken by us in the laboratory.</p>
