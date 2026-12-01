---
layout: project
title: Two-stage speed increaser for a 1150 kW wind turbine
summary: Machine-design verification of the gearbox of a 1150 kW wind turbine, covering the shafts against static and fatigue failure, the rolling bearings under variable load and the helical gears according to DIN 3990.
card: Shafts, bearings and helical gears of a wind-turbine gearbox, verified step by step against static, fatigue and DIN criteria.
context: Politecnico di Torino · Machine Design
date_label: June 2025
team: Pair project with Simone Kodra
tools: [MATLAB, Shaft design, Fatigue, Rolling bearings, DIN 3990]
order: 15
cover: images/cover-gearbox-scheme.png
math: true
category: mechanical
key_result: "Shafts and bearings verified (minimum static safety factor 4.85, bearing life 66,700 h against 50,000 h); the DIN check flagged the helical stage for redesign."
---


## Problem

The gearbox of a wind turbine raises the slow rotor speed to the speed of the generator. In this one, a planetary stage is followed by a helical wheel–pinion stage, with an overall ratio of 41.63. The rotor delivers 1150 kW at 24.5 rpm, which means an input torque of about 448 kNm. The project verified the high-speed parts of the gearbox: the two shafts of the second stage, their bearings and the gears.

<figure>
  <img src="images/gearbox-section.png" alt="Cross-section drawing of the two-stage wind turbine gearbox with planetary and helical stages">
  <figcaption>Section of the gearbox, provided with the assignment.</figcaption>
</figure>

## Method

- **Static design**: gear forces, bearing reactions and the distributions along each shaft of bending moments in two planes, torque, axial load, section properties and stresses, up to the equivalent stress and the safety factor against yielding (36NiCrMo16 steel).
- **Fatigue**: the critical sections (shoulders, grooves, keyways, splines) checked on the Haigh diagram with notch, size and surface factors.
- **Bearings**: rating life of the three bearings at full power, then the SKF life of the weakest one under variable load with Miner's rule, against a required 50,000 operating hours; bearing assembly and fits.
- **Gears**: bending and pitting safety factors of the helical pinion and wheel according to DIN 3990, then the effect of a symmetric profile shift.

<figure>
  <img src="images/shaft1-layout.png" alt="Dimensioned layout of the high-speed shaft with bearings and gear seat">
  <figcaption>Dimensional layout of the high-speed shaft (shaft 1) drawn over the gearbox section.</figcaption>
</figure>

<figure>
  <img src="images/shaft1-loads.png" alt="Shaft layout and free-body diagram with gear forces and bearing reactions">
  <figcaption>Shaft 1: layout, gear forces and bearing reactions used for the static calculation.</figcaption>
</figure>

## Results

**Shafts.** Both shafts are statically verified, with minimum safety factors of 4.85 for the high-speed shaft and 17.4 for the other. The fatigue check was run at every critical section (shoulders, grooves, gear seat) on the FKM Haigh diagram: all of them pass for infinite life, the lowest safety factor being 1.57.

<figure>
  <img src="images/fatigue-sections.png" alt="High-speed shaft with the critical sections S1 to S5 marked between bearings A and B">
  <figcaption>Critical sections of the high-speed shaft checked for fatigue.</figcaption>
</figure>

<figure>
  <img src="images/haigh-diagram.png" alt="FKM Haigh diagram with the working point of one section inside the fatigue limit">
  <figcaption>FKM Haigh diagram of one section: the working point lies inside the fatigue limit.</figcaption>
</figure>

**Bearings.** The turbine does not run at full power all the time, so the bearing life was computed on a load spectrum of four wind conditions combined with Miner's rule. All bearings exceed the required life; the weakest reaches about 66,700 hours against 50,000 h.

<figure>
  <img src="images/load-spectrum.png" alt="Generator power and speed against wind speed with four working conditions and their share of time">
  <figcaption>Load spectrum: four working conditions with their share of operating time.</figcaption>
</figure>

<figure>
  <img src="images/bearing-assembly.png" alt="Section of the bearing arrangement of the output shaft with the numbered components">
  <figcaption>Bearing arrangement of the output shaft.</figcaption>
</figure>

**Gears.** The DIN 3990 check is where the design falls short. Only the wheel passes for surface fatigue; both gears fail the bending check (safety factors 0.77 and 0.93 against 1.8) and the pinion also fails pitting (0.56 against 1.4). A symmetric profile shift only moves the margin from one gear to the other, so the report recommends a wider face for both gears.

<figure>
  <img src="images/gear-stage.png" alt="Gearbox section with the helical wheel and pinion highlighted and the gear data">
  <figcaption>The helical stage checked against DIN 3990.</figcaption>
</figure>

## My role

Simone Kodra calculated the bearing reactions, the gear kinematics and the fatigue verification. I did the static design of the shafts, the gear and bearing calculations, and all the plots.

## Limitations

Only the second stage of the gearbox was verified, with standard-based analytical methods and no finite-element check; the helical stage still needs a redesign.

## What I learned

How a design check is chained together: every result feeds the next one, from forces and moments to stresses, safety factors and lifetimes. And a calculation is only useful if it can say no, as it did for the pinion.

<p class="note">Pair project with Simone Kodra, Machine Design course, Politecnico di Torino, A.Y. 2024/2025. Gearbox drawing and input data provided with the assignment.</p>
