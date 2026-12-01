---
layout: project
title: CO formation and burnout in a straw-fired boiler
summary: A one-dimensional model of the freeboard of the 33 MW Masnedø straw-fired grate boiler, combining particle entrainment, char burnout and gas-phase CO kinetics to explain its high CO emissions.
card: Entrainment, char burnout and CO kinetics along the freeboard explain the CO peaks of a 33 MW biomass boiler.
context: DTU · 28244 Combustion and High Temperature Processes
date_label: December 2025
team: Individual project
tools: [MATLAB, Chemical kinetics, Particle dynamics, Char oxidation, ODE solvers]
order: 7
cover: images/cover-co-avedore.jpg
links:
  - label: Source code (MATLAB)
    url: https://github.com/giuliolasala/giuliolasala.github.io/tree/main/projects/co-straw-boiler/code
category: combustion
key_result: "Char particles larger than about 243 µm finish burning in the cold upper freeboard, where CO no longer oxidises: a mechanism behind the measured CO peaks."
---


## Problem

The 33 MW Masnedø boiler in Denmark burns straw on a vibrating grate. It emits 200–400 ppm of CO in steady operation, much more than comparable units, and sharp CO peaks right after each grate vibration. Part of the burnout is evidently not completed before the flue gas reaches the colder upper part of the furnace.

Two mechanisms could explain it: **stratification**, where CO-rich gas meets the secondary air only when it is already too cold, and **entrained char**, where coarse fragments lifted by the vibrations burn too late. The aim was to test both against the measured temperature and oxygen profiles and to suggest operating changes.

## Model

- **Flow path**: the furnace sketch mapped onto a one-dimensional mean streamline, with flue-gas flow from a stoichiometric balance of the straw and a plug-flow residence time.
- **Measured profiles**: oxygen and temperature measurements along the freeboard, interpolated with a shape-preserving scheme.
- **Entrainment**: drag against gravity for spherical char particles, with Stokes and Schiller–Naumann correlations, giving the largest particle the gas can carry.
- **Char burnout**: shrinking-particle model with surface kinetics and external mass transfer in series.
- **Gas-phase CO**: Dryer–Glassman oxidation kinetics integrated along the path.

<figure>
  <img src="images/o2-temperature-profiles-orig.png" alt="Measured and interpolated oxygen and temperature profiles along the furnace path">
  <figcaption>Measured and interpolated oxygen (left) and temperature (right) along the freeboard path coordinate s.</figcaption>
</figure>

## Results

**Entrainment.** At the mean gas velocity of 2.95 m/s, drag balances the particle weight at about 736 µm with the Stokes correlation and about 1020 µm with Schiller–Naumann. The gas can therefore lift char particles far larger than the typical 10–80 µm of entrained straw char, so coarse fragments thrown up by the grate vibrations are carried into the freeboard.

<figure>
  <img src="images/force-profile.png" alt="Weight and drag forces against particle radius; the intersections give the largest particle the gas can carry">
  <figcaption>Weight and drag forces on a char particle against its radius: the intersections give the entrainment limit.</figcaption>
</figure>

**Char burnout.** Particles up to 80 µm burn out within 0.6 s, and 150 µm particles at s = 15.15 m. The largest size that still burns out completely before the outlet is about 243 µm; 443 µm and 736 µm particles leave the boiler only partly converted.

<figure>
  <img src="images/char-conversion.png" alt="Char conversion and particle radius along the path for six initial diameters and the critical diameter">
  <figcaption>Char conversion (top) and particle radius (bottom) for diameters from 10 to 736 µm; dashed: critical size, 243 µm.</figcaption>
</figure>

**Gas-phase CO.** The gas spends about 7.2 s between the lower freeboard and the outlet. CO released at the start of the freeboard or where 150 µm char burns out is fully oxidised; the same CO at a constant 900 K hardly reacts at all.

<figure>
  <img src="images/gas-phase-cases.png" alt="CO concentration along the path for three cases: start at the lower freeboard, start at the char burnout point, and start at the burnout point at 900 K">
  <figcaption>CO oxidation along the path: Case A starts at the lower freeboard, Case B where 150 µm char burns out, Case C as B but at a constant 900 K.</figcaption>
</figure>

Effective oxidation needs temperatures above about 1000–1050 K. From the measured profile this threshold is crossed around s ≈ 14–16 m: further up, the oxidation time becomes longer than the residence time left and CO is effectively frozen.

<figure>
  <img src="images/co-temperature-orig.png" alt="CO concentration along the path for three constant gas temperatures, decaying much faster at higher temperature">
  <figcaption>Gas-phase CO oxidation at three constant temperatures: a 100–200 K drop slows burnout dramatically.</figcaption>
</figure>

Combining the two effects, particles that finish burning above the hot zone release CO that leaves the boiler: the exit CO stays at zero up to 150 µm and rises steeply for larger particles.

<figure>
  <img src="images/co-exit-diameter.png" alt="Exit CO against initial particle diameter: zero up to 150 micrometres, then rising to about 1000 ppm at 240 micrometres">
  <figcaption>Exit CO against initial char particle diameter.</figcaption>
</figure>

**What it means.** The steady 200–400 ppm baseline points to stratification, the peaks after each vibration to entrained coarse char. Better secondary-air penetration with a more stable hot zone, and gentler or phased grate vibrations, would address the two mechanisms.

## Limitations

The one-dimensional, plug-flow description ignores recirculation and turbulent mixing, and the measured profiles are sparse. The model explains the mechanisms and their trends; it does not predict the CO level quantitatively.

## What I learned

Two competing explanations can be told apart with simple models, if each one is followed to its consequences and checked against the measured profiles.

<p class="note">Operating data and measurements of the Masnedø boiler provided with DTU course 28244. Cover photo: Avedøre Power Station, Copenhagen, by G®iffen (Wikimedia Commons, public domain); not the plant studied.</p>
