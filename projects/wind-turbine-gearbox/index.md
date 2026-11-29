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
cover: images/cover-shaft.png
math: true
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

**Shafts.** Both shafts are statically verified, with minimum safety factors of 4.85 for the high-speed shaft and 17.4 for the other. All critical sections also pass the fatigue check for infinite life; the lowest fatigue safety factor is 1.57.

<figure>
  <img src="images/shaft1-bending-moment.png" alt="Resultant bending moment along shaft 1 with a peak at the gear seat">
  <figcaption>Resultant bending moment along shaft 1.</figcaption>
</figure>

<figure>
  <img src="images/shaft1-equivalent-stress.png" alt="Equivalent stress along shaft 1">
  <figcaption>Equivalent stress along shaft 1, used for the static safety factor.</figcaption>
</figure>

**Bearings.** All three bearings exceed the required life. The weakest one reaches about 66,700 hours under the variable-load spectrum, above the 50,000 h requirement.

**Gears.** The DIN check exposed a weak point: the wheel passes for surface fatigue, but the pinion does not pass for either bending or pitting. A symmetric profile shift did not solve the problem, so the design needs a wider face or a larger pinion.

## What I learned

How a design check is chained together: every result feeds the next one, from forces and moments to stresses, safety factors and lifetimes. And a calculation is only useful if it can say no, as it did for the pinion.

<p class="note">Pair project with Simone Kodra, Machine Design course, Politecnico di Torino, A.Y. 2024/2025. Gearbox drawing and input data provided with the assignment.</p>
