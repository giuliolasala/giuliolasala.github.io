---
layout: project
title: Digital twin of a chiller for evaporator-fouling assessment
summary: A transient, physics-based model of an ASHRAE water-cooled chiller built in Dymola, validated against measured operating data and used as a digital test bench to see how evaporator fouling propagates through the controlled system.
card: Dymola digital twin of a water-cooled chiller, used to isolate how evaporator fouling shows up behind the controllers.
context: DTU · 41417 Digitalization of Thermal Energy Technologies
date_label: December 2025
team: Group of 5, with Trausti Lúkas Adamsson, Örvar Ernir Elvarsson, Orri Freyr Ingimundarson and Salvatore Specchia
tools: [Dymola, Modelica, ThermoFluidStream, EES, Python]
order: 13
cover: images/cover-chiller-cycle.png
math: true
category: energy
key_result: "Evaporator fouling stays invisible in the controlled temperatures and shows up as a lower evaporating pressure and a higher compressor work."
---


## Problem

Fouling of a chiller evaporator builds up slowly and is hidden by the control system: the chilled-water temperature stays on its set point while the machine quietly works harder. Because it develops together with changing operating conditions, its effect cannot be isolated from field measurements alone. The project built a digital twin of a real chiller to reproduce fouling under controlled conditions and see where it becomes visible.

## Model

- **Case study**: the water-cooled R134a chiller of the ASHRAE 1043-RP fault-detection dataset, with shell-and-tube evaporator and condenser, a variable-speed centrifugal compressor and an expansion valve.
- **Dynamic model** in Dymola with the ThermoFluidStream library: discretised counter-flow heat exchangers calibrated on the clean conductance $$UA$$ (within about 2% of an EES design model), driven by the measured water inlet temperatures and flow rates over about 52,000 s.
- **Control**: two PI controllers, compressor speed for the chilled-water outlet temperature and valve opening for the evaporator superheat, tuned with step tests.
- **Fouling**: an extra wall resistance growing linearly in time, $$R_\text{diff} = R_f\,t$$, implemented in a modified heat-exchanger component, for 20% and 50% loss of the nominal $$UA$$.

<figure>
  <img src="images/chiller-schematic.png" alt="Schematic of the chiller with compressor, condenser, expansion valve and evaporator">
  <figcaption>The chiller: compressor, condenser, thermostatic expansion valve and evaporator, with the water circuits.</figcaption>
</figure>

<figure>
  <img src="images/dymola-model.png" alt="Dymola diagram of the chiller model with heat exchangers, compressor, valve, controllers and boundary conditions">
  <figcaption>The chiller model in Dymola (ThermoFluidStream library).</figcaption>
</figure>

## Results

**Validation.** Driven by the measured inputs, the clean model reproduces the evaporator load of the real chiller within a few percent. Compressor work and evaporating pressure follow the measured trends with a systematic offset (about 20 kW and 100 kPa), which limits absolute COP predictions but not the comparison between clean and fouled cases.

<figure>
  <img src="images/validation-evaporator-load.png" alt="Parity plot of simulated against measured evaporator load, within five percent">
  <figcaption>Simulated against measured evaporator load, with ±5% and ±10% bands.</figcaption>
</figure>

**Fouling.** The imposed resistance makes the overall conductance decay over time. The PI controllers keep the water outlet temperature and the superheat on their set points, so fouling is not visible in the temperatures. It appears instead as a lower evaporating pressure, a higher compressor effort and a lower COP.

<figure>
  <img src="images/ua-degradation.png" alt="Evaporator UA against time for the clean case and the 20 and 50 percent fouling cases">
  <figcaption>Evaporator conductance UA over time for the clean case and 20% and 50% fouling.</figcaption>
</figure>

<figure>
  <img src="images/evaporating-pressure-fouling.png" alt="Evaporating pressure against time for the three fouling levels, lower for stronger fouling">
  <figcaption>Evaporating pressure for the three fouling levels.</figcaption>
</figure>

<figure>
  <img src="images/compressor-work-fouling.png" alt="Compressor work against time for the three fouling levels, higher for stronger fouling">
  <figcaption>Compressor work for the three fouling levels.</figcaption>
</figure>

## My role

I contributed to the concept of the study and implemented the fouling model in Dymola, rewriting the heat-exchanger component so that its wall resistance grows over time.

## Limitations

The compressor model needs a better calibration before absolute power and COP can be trusted. With that, validation on more datasets and residual-based estimation, the same model could become the core of a predictive-maintenance service.

## What I learned

A model is worth most where measurements cannot go: here it isolated a fault that the controllers hide.

<p class="note">Group project, DTU course 41417, with Trausti Lúkas Adamsson, Örvar Ernir Elvarsson, Orri Freyr Ingimundarson and Salvatore Specchia. Operating data: ASHRAE research project 1043-RP.</p>
