---
layout: project
title: Servo-hydraulic actuator for vehicle dynamic testing
summary: State-space modelling and control of a servo-hydraulic actuator for a road simulator, from the servo-valve dynamics to a cylinder carrying a quarter-car payload, with pole placement, PD and LQR controllers.
card: State-space models and LQR control of a servo-valve and cylinder that shake a quarter-car on a road simulator.
context: DTU · 41563 Fluid Power and Motion Control
date_label: May 2026
team: Individual project
tools: [MATLAB, State-space control, LQR, Hydraulics]
order: 16
cover: images/cover-servo-valve.png
math: true
links:
  - label: Source code (MATLAB)
    url: https://github.com/giuliolasala/giuliolasala.github.io/tree/main/projects/servo-hydraulic-actuator/code
---

## Problem

Road simulators use servo-hydraulic actuators to reproduce the vertical motion a car feels on the road. They need high force, fast response and accurate tracking. This project built the model of such an actuator step by step, from the servo valve alone to a cylinder carrying the body of a car, and designed controllers for it.

## Method

1. **Servo valve**: a second-order state-space model of the spool, identified from catalogue frequency-response data (MOOG valves) as a function of supply pressure.
2. **Valve control**: eight MOOG 79 series configurations compared in open loop, then pole placement to cut the rise time of the slowest valve and the overshoot of the most oscillatory one.
3. **Hydraulic cylinder**: nonlinear pressure–flow and mechanical equations, static operating points, and a linearised model checked against the nonlinear one.
4. **Coupled actuator**: a Bosch Rexroth CGH1 125/70 cylinder with a MOOG 79 valve at 210 bar, a six-state linear model; eigenvalue sweeps over area, stroke and supply pressure.
5. **Control**: PD feedback on piston position and full-state LQR.
6. **Vehicle payload**: a 2-DOF quarter-car model (ride mode 1.31 Hz, wheel hop 14.6 Hz) mounted on the piston, giving an eight-state model with new PD and LQR controllers.

<figure>
  <img src="images/servo-valve-bode.png" alt="Bode diagram of the servo-valve model for supply pressures from 50 to 210 bar">
  <figcaption>Servo-valve frequency response: higher supply pressure raises the bandwidth.</figcaption>
</figure>

<figure>
  <img src="images/pole-placement.png" alt="Open-loop and pole-placement step responses of the spool for rise-time and overshoot reduction">
  <figcaption>Pole placement on the servo valve: faster rise (left) and lower overshoot (right) than open loop.</figcaption>
</figure>

## Results

**Linear or nonlinear?** The linearised cylinder model follows the nonlinear one for small perturbations, but it becomes physically wrong for large commands, predicting negative chamber pressures or pressures above the supply.

<figure>
  <img src="images/nonlinear-vs-linear.png" alt="Pressures, piston position and velocity after a step: nonlinear and linearised models overlapping">
  <figcaption>Nonlinear (solid) and linearised (dashed) transients at 180 bar for three piston velocities.</figcaption>
</figure>

**Control.** Feeding back only piston position and velocity (PD) damps the hydraulic mode only a little. Full-state LQR, which also uses the chamber pressures and the spool states, damps it much more and tracks the reference closely while keeping the command within ±10 V.

<figure>
  <img src="images/lqr-eigenvalues.png" alt="Open-loop, PD and LQR closed-loop eigenvalues in the complex plane">
  <figcaption>Open-loop poles and closed-loop poles with PD and with two LQR designs.</figcaption>
</figure>

<figure>
  <img src="images/lqr-tracking.png" alt="Piston displacement and velocity tracking a 0.5 Hz sine with LQR, with the control voltage">
  <figcaption>LQR tracking of a 0.5 Hz reference: piston displacement, velocity and command voltage.</figcaption>
</figure>

**With the car on top.** With the quarter-car mounted, LQR designed on the eight-state model still tracks the reference. The loaded actuator behaves as a low-pass system: relative to 1 Hz, the amplitude drops by 3 dB at about 1.4 Hz and by 6 dB at about 2.0 Hz, and above about 28 Hz the voltage needed to keep the same amplitude exceeds the 10 V limit.

<figure>
  <img src="images/quarter-car-tracking.png" alt="Open-loop and closed-loop piston response with the quarter-car payload">
  <figcaption>Loaded actuator: open-loop response, LQR tracking and payload displacement.</figcaption>
</figure>

<figure>
  <img src="images/frequency-attenuation.png" alt="Displacement gain, attenuation and required voltage against input frequency for the loaded actuator">
  <figcaption>Loaded actuator against frequency: gain, attenuation relative to 1 Hz and the voltage needed to hold the amplitude.</figcaption>
</figure>

## Limitations

The models are linear around operating points. Large or fast tests would need pressure and spool saturation, cavitation, leakage, friction and nonlinear valve flow.

<p class="note">Individual project, DTU course 41563. Valve and cylinder data from MOOG and Bosch Rexroth catalogues.</p>
