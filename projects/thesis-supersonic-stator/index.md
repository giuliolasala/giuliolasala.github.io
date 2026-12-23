---
layout: project
title: Shape optimisation of supersonic stator blades for two-phase turbines
summary: An automated CFD shape-optimisation framework, assisted by machine learning, for a supersonic stator blade working with two-phase cyclopentane.
card: Automated CFD, Gaussian-process surrogates and Bayesian optimisation cut the residual loss of a two-phase supersonic stator by 15.7%.
context: Master's thesis · Politecnico di Torino and DTU Construct
date_label: June 2026
team: Individual thesis, supervised by Prof. Daniela Anna Misul (PoliTo) and by Prof. Fredrik Haglind, Roberto Agromayor and Andrea Cioffi (DTU)
tools: [ANSYS Fluent, ANSYS Workbench, Python, Gaussian process regression, Bayesian optimisation, B-splines]
featured: true
order: 1
cover: images/cover-mach-v3.png
math: true
links:
  - label: Full thesis (PDF, Politecnico di Torino)
    url: https://webthesis.biblio.polito.it/43805/1/tesi.pdf
category: cfd
key_result: "Isentropic efficiency raised from 0.9700 to 0.9747, a 15.7% cut of the residual loss, with mass flow and outlet angle kept on target."
---


## Problem

Two-phase turbines can recover the expansion work that is otherwise dissipated in the throttling valves of power and refrigeration systems. Designing them is hard: the expansion of a mostly liquid mixture combines phase change, non-ideal thermodynamics, a low speed of sound, choking and shock waves.

The stator is the most critical component. It takes the main pressure drop, sets the mass flow rate and the flow delivered to the rotor, and is very sensitive to small changes in blade shape. The thesis asked whether that shape could be improved automatically, with a limited number of CFD runs, while keeping the mass flow and the outlet flow angle at their baseline values. It was carried out in the Sustainable Thermal Power research group at DTU, within the Training42Phase project.

<figure>
  <img src="images/workflow-v2.png" alt="Diagram of the surrogate-based CFD shape optimisation workflow in eleven steps, from baseline CFD to final validation">
  <figcaption>Surrogate-based CFD shape optimisation workflow, from the baseline geometry to the CFD-validated optimum.</figcaption>
</figure>

## Method

- **Baseline blade**: a supersonic nozzle profile from the method of characteristics, turned into a closed periodic blade and rebuilt with a cubic B-spline.
- **Fluid model**: a homogeneous-equilibrium barotropic model of cyclopentane, with the fluid properties prescribed as functions of pressure. It gives a robust closure for many repeated steady RANS simulations.
- **Automated CFD**: geometry generation, meshing and RANS simulations in ANSYS Workbench and Fluent, scripted with journal files and run without manual steps.
- **Design space**: the normal displacements of 13 B-spline control points, with bounds scaled on the throat width.
- **Initial data**: a hybrid Latin hypercube design of experiments with 104 geometries, 103 of which passed the CFD acceptance criteria.
- **Surrogates**: three independent Gaussian process regression models for the isentropic efficiency indicator, the outlet angle ratio and the mass flow ratio. Together they form a penalised objective that rewards efficiency and penalises deviations from the baseline outlet angle and mass flow.
- **Optimisation**: because each prediction comes with an uncertainty, the models drive a Bayesian optimisation loop with a logarithmic expected-improvement acquisition. Over 50 iterations the most informative geometries are run in CFD and added to the training data.

<figure>
  <img src="images/parametrization-v2.png" alt="Blade contour with fixed and active B-spline control points numbered along the profile">
  <figcaption>B-spline parametrisation: only the active control points (green) move during the optimisation.</figcaption>
</figure>

## Results

### Efficiency

The best optimised design raised the isentropic efficiency indicator from 0.9700 for the baseline to 0.9747, a 15.7% reduction of the residual loss factor $$\zeta = 1 - \eta_{is}$$. Almost every geometry proposed by the optimiser beat both the baseline and the best sample of the initial design of experiments.

<figure>
  <img src="images/loss-factor-v2.png" alt="Loss factor of every geometry evaluated in CFD during the Bayesian optimisation, and its reduction relative to the baseline">
  <figcaption>Loss factor of each CFD-evaluated candidate (top) and its reduction relative to the baseline (bottom).</figcaption>
</figure>

### Objective

The penalised objective, which combines efficiency with the outlet-angle and mass-flow penalties, improved from 0.9422 for the best design-of-experiments sample to 0.9500 within 50 Bayesian optimisation iterations.

<figure>
  <img src="images/bo-convergence-v2.png" alt="Best CFD objective found so far against Bayesian optimisation iteration, above the baseline and initial sampling lines">
  <figcaption>Best CFD-validated objective over the 50 iterations, against the baseline and the best initial sample.</figcaption>
</figure>

### Constraints

The gain does not come at the cost of the operating point: in the best design the mass flow ratio stays within 0.02% of its target and the outlet-angle deviation below 0.03%.

<figure>
  <img src="images/constraint-violation.png" alt="Outlet angle and mass flow constraint violations for each Bayesian optimisation iteration, with the tolerance lines">
  <figcaption>Outlet-angle and mass-flow deviations of each candidate, with their tolerances.</figcaption>
</figure>

### Geometry and flow

The optimised blade keeps the global flow topology. The gain comes from localised changes of the suction side, and the density-gradient field shows weaker shock reflections downstream of the trailing edge.

<figure>
  <img src="images/geometry-comparison-v2.png" alt="Baseline, best DOE and best optimised blade contours overlapped">
  <figcaption>Baseline, best sampled and optimised blade: the changes are local, on the suction side.</figcaption>
</figure>

<figure>
  <img src="images/density-gradient-comparison-v2.png" alt="Density-gradient fields around the blades for the baseline and the optimised design">
  <figcaption>Density gradient (numerical schlieren) for the baseline and the optimised blade.</figcaption>
</figure>

### Surrogate models

The surrogates also learned during the optimisation: the cross-validated R² of the efficiency and outlet-angle models rose from 0.66 and 0.76 to 0.92 and 0.91. The predictions for the new BO candidates fall mostly within ±0.25% of the CFD values.

<figure>
  <img src="images/eta-parity-v2.png" alt="Parity plot of efficiency predicted by the Gaussian process against CFD for the BO candidates">
  <figcaption>Predicted against CFD efficiency for the Bayesian optimisation candidates.</figcaption>
</figure>

<figure>
  <img src="images/surrogate-cv-parity-final.png" alt="Cross-validated parity plot of the final efficiency surrogate trained on design of experiments and optimisation data">
  <figcaption>Cross-validated efficiency predictions of the final surrogate, trained on all CFD data.</figcaption>
</figure>

## My role

The baseline nozzle contour from the method of characteristics and the barotropic thermodynamic model were the starting point of the project. I developed the whole simulation and optimisation framework on top of them: the throat-scaled B-spline parametrisation of the blade, the automated ANSYS Workbench and Fluent pipeline for geometry, meshing and RANS simulations, the Gaussian process surrogates, and the sequential Bayesian optimisation loop with adaptive retraining.

## Limitations

The result is a CFD-validated local improvement under the chosen parametrisation and barotropic assumptions, not a global optimum. Natural extensions are other exit Mach numbers, trailing-edge thicknesses and working fluids, a larger design space with a minimum-thickness constraint, and constrained Bayesian optimisation.

## What I learned

How to make an expensive CFD loop affordable: automate every step, let a surrogate with honest uncertainty choose where to spend the next simulation, and confirm every promising design in CFD before trusting it.

<p class="note">Thesis carried out at DTU Construct, Section of Thermal Energy, within the Training42Phase project. The code and data of the thesis belong to the research project and are not published here.</p>
