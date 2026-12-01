---
layout: project
title: Laminar–turbulent transition and adjoint shape optimisation of an airfoil
summary: Steady RANS simulations in STAR-CCM+ of the DU00-W-212 wind-turbine airfoil with the γ–Reθ transition model, followed by an automated adjoint-based shape optimisation that raised the lift-to-drag ratio by about 45%.
card: Transition modelling on a wind-turbine airfoil, then an adjoint loop that raised L/D by about 45%.
context: DTU · 41316 Advanced CFD
date_label: November 2025
team: Pair project with Riccardo Padoan
tools: [STAR-CCM+, γ–Reθ transition model, Adjoint solver, Mesh morphing]
order: 5
cover: images/cover-airfoil-v2.png
math: true
category: cfd
key_result: "Adjoint shape optimisation raised the lift-to-drag ratio from about 42 to 61 (+45%)."
---


## Problem

On a wind-turbine airfoil a large part of the boundary layer can stay laminar, and where it turns turbulent changes both lift and drag. The project first assessed how transition modelling and inflow turbulence affect the predicted performance of the DU00-W-212 airfoil, then used the adjoint method to reshape it for a higher lift-to-drag ratio.

## Setup

- 2D steady, constant-density flow over a 1 m chord, SST $$k$$–$$\omega$$ turbulence model with the $$\gamma$$–$$Re_\theta$$ transition model.
- Polyhedral mesh with prism layers keeping $$y^+ < 1$$ on the airfoil, and wake refinement; a three-mesh study changed $$C_L$$ and $$C_D$$ by less than 0.5% between the base and fine meshes.
- Cases: baseline (0.5% inlet turbulence), 5% turbulence with transition on and off, and $$\alpha$$ = 4° compared with digitised reference data.

<figure>
  <img src="images/velocity-baseline.png" alt="Velocity field and streamlines around the DU00-W-212 airfoil at zero angle of attack">
  <figcaption>Velocity field around the DU00-W-212 airfoil, α = 0°.</figcaption>
</figure>

## Transition modelling

At the baseline condition the skin friction drops almost to zero near 40% of the chord and then jumps up: a laminar separation bubble followed by turbulent reattachment ($$C_L$$ = 0.316, $$C_D$$ = 0.0075).

<figure>
  <img src="images/cf-baseline.png" alt="Skin friction coefficient along the chord with a sharp drop and rise near 40 percent chord">
  <figcaption>Skin-friction coefficient: the dip and jump near x ≈ 0.4 m mark the laminar separation bubble and transition.</figcaption>
</figure>

Raising the inflow turbulence to 5% nearly doubles the drag. Switching the transition model off makes the boundary layer turbulent from the leading edge. At α = 4° the transitional simulation gives $$C_L$$ = 0.79 and $$C_D$$ = 0.0089, against 0.73 and 0.0135 for the fully turbulent one, and matches the reference pressure distribution much better.

<figure>
  <img src="images/tvr-transition-on.png" alt="Turbulent viscosity ratio with transition model on: laminar region up to mid-chord and a thin wake">
  <figcaption>Turbulent viscosity ratio, transition model on: laminar up to about mid-chord.</figcaption>
</figure>

<figure>
  <img src="images/tvr-transition-off.png" alt="Turbulent viscosity ratio with transition model off: turbulence from the leading edge and a thicker wake">
  <figcaption>Turbulent viscosity ratio, transition model off: turbulent from the leading edge.</figcaption>
</figure>

<figure>
  <img src="images/cp-vs-reference.png" alt="Pressure coefficient at four degrees for transition on and off compared with reference data">
  <figcaption>Pressure coefficient at α = 4°, transition on and off, against digitised reference data.</figcaption>
</figure>

## Adjoint shape optimisation

The cost function was $$C_L/C_D$$ at α = 0°. An automated loop in STAR-CCM+ alternated primary and adjoint solutions and deformed the surface through a morphing field scaled by the adjoint sensitivities, with the step reduced between cycles to keep the mesh valid: six primary and five adjoint runs.

<figure>
  <img src="images/cl-cd-optimisation.png" alt="Lift and drag coefficients across the optimisation cycles, lift rising in steps and drag nearly constant">
  <figcaption>Lift and drag across the optimisation cycles: each step is a new geometry.</figcaption>
</figure>

Lift rises after each cycle while drag stays almost constant, and $$C_L/C_D$$ goes from about 42 to 61, roughly +45%. The sensitivities concentrate at the trailing edge, and the optimiser deflects it in a way that acts like a small Gurney flap, adding camber and lift with little drag penalty.

<figure>
  <img src="images/cp-optimised.png" alt="Pressure coefficient of the initial and optimised airfoils">
  <figcaption>Pressure coefficient of the initial and optimised geometry.</figcaption>
</figure>

<figure>
  <img src="images/optimised-trailing-edge.png" alt="Mesh near the trailing edge of the optimised airfoil showing the deflected trailing edge">
  <figcaption>Trailing edge of the optimised geometry.</figcaption>
</figure>

## My role

I set up and ran all the simulations, including the mesh study, the transition cases and the automated adjoint loop, and did the post-processing. Riccardo Padoan wrote the report from these results.

## Limitations

2D steady RANS at a single Reynolds number. The optimisation targeted one angle of attack, and the deflected trailing edge was not checked off-design or for manufacturability.

## What I learned

On a wind-turbine airfoil, transition modelling changes the predicted drag by tens of percent; and adjoint sensitivities point straight at where the geometry matters, here the trailing edge.

<p class="note">Pair project with Riccardo Padoan, DTU course 41316. Simulations in Siemens STAR-CCM+; simulation files are not available. Reference data: AVATAR project, <em>Investigation of wavy surface blade sections</em>.</p>
