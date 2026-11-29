---
layout: project
title: FD and FV discretisation of convection–diffusion
summary: Convergence tests of finite-difference stencils, then a 2D finite-volume solver for steady convection–diffusion in a square cavity, with central (CDS) and upwind (UDS) convection, checked against the exact 1D solution and a global heat balance.
card: Finite-difference orders verified, and a finite-volume solver where upwinding trades accuracy for stability.
context: DTU · 41317 Computational Fluid Dynamics
date_label: March 2026
team: Individual project
tools: [MATLAB, Finite differences, Finite volumes, CDS / UDS, Linear solvers]
order: 6
cover: images/cover-cfd-field.png
math: true
links:
  - label: Source code (MATLAB)
    url: https://github.com/giuliolasala/giuliolasala.github.io/tree/main/projects/fd-fv-convection-diffusion/code
---

## Problem

Two questions from the course: do finite-difference stencils reach their theoretical order on smooth and clustered grids, and what does upwinding cost in accuracy when a finite-volume solver handles convection in a 2D cavity?

## Method

**Part I (finite differences).** Stencil weights are computed from Taylor-series matching for any set of points. The derivative error is measured on interior nodes only, so that it reflects the truncation error of the stencil and not the boundary closure. The same routines are then used for a clustered grid, for a 2D mixed derivative built with Kronecker products, and for a Poiseuille flow written as a linear system.

**Part II (finite volumes).** Each control volume gives an algebraic equation

$$a_P T_P = a_W T_W + a_E T_E + a_S T_S + a_N T_N + b_P$$

Diffusion is always central. Convection is either CDS (central) or UDS (upwind), and the assembled sparse system is solved with MATLAB's direct backslash, so that the errors are discretisation errors only. Wall fluxes are computed from the boundary data, and the global heat balance is checked.

## Results

**Finite differences.** The observed orders on the even grid are 0.99, 1.95 and 3.93 for the forward, central and five-point stencils, against expected orders 1, 2 and 4. On the clustered grid for the function $1/(1+25x^2)$, the five-point stencil keeps close to fourth order, with observed orders between 3.3 (uniform grid) and 3.9 (clustered).

<figure>
  <img src="images/fig-fd-derivative-error.png" alt="Log-log plots of the maximum error of three finite-difference derivative stencils versus grid spacing and number of points.">
  <figcaption>Maximum error of the derivative for the forward, central and five-point stencils, versus grid spacing (left) and number of points (right). The slopes match the expected orders.</figcaption>
</figure>

**Uniform flow, Pe = 10 (Problem 1a).** The exact solution is one-dimensional, so the 2D solver can be checked directly. The fitted order is 1.98 for CDS and 0.92 for UDS, which matches the expected second and first order.

<figure>
  <img src="images/fig-uniform-flow-error.png" alt="Log-log plots of the maximum discretisation error versus number of cells and grid spacing for CDS and UDS, with fitted slopes.">
  <figcaption>Maximum discretisation error for CDS and UDS, versus number of cells n (left) and grid spacing h (right). Fitted orders: 1.98 for CDS, 0.92 for UDS.</figcaption>
</figure>

The centreline profiles show the cost of upwinding. CDS is already close to the exact profile from n = 25, while UDS remains visibly smeared near the outlet at every mesh shown.

<figure>
  <img src="images/fig-centreline-profiles.png" alt="Centreline temperature profiles for CDS and UDS at n = 10 to 200, compared with the exact solution.">
  <figcaption>Centreline temperature for n = 10 to 200, with the exact solution dashed. CDS converges quickly; UDS is more diffusive.</figcaption>
</figure>

**Corner flow, Pe = 10 (Problem 2a).** Here there is no analytical solution, so the checks are the global heat balance and the convergence of the west-wall diffusive flux. The heat-balance residual stays below 10⁻¹⁰ for both schemes up to n = 1000. The flux with CDS is almost grid independent from n = 100, while UDS approaches the same value only slowly, because its numerical diffusion is larger on coarse grids.

<figure>
  <img src="images/fig-west-flux-vs-mesh.png" alt="West-wall diffusive flux versus number of cells for CDS and UDS.">
  <figcaption>West-wall diffusive flux versus n for CDS (flat) and UDS (converging from above).</figcaption>
</figure>

**Péclet sweep (Problem 2b).** With UDS, the west-wall flux was computed for Pe from 1 to 10⁸ and three meshes (n = 25, 50, 100). At large Pe the flux levels off, but at a value that depends on the mesh: about −50, −100 and −200. The wall boundary layer becomes thinner than one cell, so the wall gradient is set by the first cell and the flux scales with 1/Δx. The plateau is therefore a property of the discretisation, not of the continuous problem.

<figure>
  <img src="images/fig-west-flux-vs-pe.png" alt="West-wall diffusive flux versus Péclet number for n = 25, 50 and 100, with CDS and UDS panels.">
  <figcaption>West-wall diffusive flux versus Pe for three meshes. The large-Pe plateau depends on n, which shows that it is numerical.</figcaption>
</figure>

## Limitations and what I learned

The corner-flow results have no reference solution. The convergence checks rely on the report's own mesh sweeps and on the heat balance. The Péclet study stops at n = 100, so the plateau values are not resolved. The main lesson is the one from Problem 2b: a converged-looking flux at high Pe can still be a mesh artefact, and a conservative scheme does not guarantee an accurate wall gradient.

## Credits and data

The functions `MYpolyval`, `WLSpolyfit` and `PlotToFileColorPDF` were provided by Prof. Harry B. Bingham (DTU) for course 41317. The course benchmark files used for sanity checks are not included in the code.

Source code: [MATLAB code](https://github.com/giuliolasala/giuliolasala.github.io/tree/main/projects/fd-fv-convection-diffusion/code). The README in that folder lists the files and how to run them.
