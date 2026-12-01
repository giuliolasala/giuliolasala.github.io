---
layout: project
title: Finite-element model of a staggered-tube heat exchanger
summary: A 2D finite-element model of the air side of a water/air heat exchanger with staggered tubes, solving the pressure-driven flow, the steady temperature field and the transient response to changes of the water temperature.
card: P1 finite elements for flow, heat transport and the transient response of a staggered-tube heat exchanger.
context: Politecnico di Torino · Numerical Modelling
date_label: July 2025
team: Group of 4, with Simone Kodra, Sergio Baldo and Michele Blundo
tools: [MATLAB, Finite elements, Advection–diffusion, Implicit Euler]
order: 12
cover: images/cover-heat-exchanger.png
math: true
links:
  - label: Source code (MATLAB)
    url: https://github.com/giuliolasala/giuliolasala.github.io/tree/main/projects/fem-heat-exchanger/code
category: numerical
key_result: "A complete finite-element chain (flow, steady heat transport and transient response) for the air side of a staggered-tube heat exchanger."
---


## Problem

The starting point was the water/air heat exchanger sized in a previous thermodynamics project: air flows upwards across a bank of finned tubes that carry hot water. The aim was to build a finite-element model of a cross-section of the air side and use it to see how pressure, velocity and temperature are distributed around the tubes, and how the air temperature responds when the water temperature changes.

<figure>
  <img src="images/heat-exchanger-layout.png" alt="CAD render of a finned-tube water/air heat exchanger, with water entering and leaving the tubes and air flowing upwards across the fins">
  <figcaption>The heat exchanger: water flows in the tubes, air crosses the fin pack from bottom to top.</figcaption>
</figure>

## Model

- **Domain**: a rectangular section of the air side crossed by six tubes in a staggered (zigzag) arrangement, modelled as circular holes.
- **Flow**: a Darcy-type law $$\mathbf{v} = -K\,\nabla p$$ with an incompressible flow gives a Laplace equation for the pressure, with the inlet and outlet pressures imposed on the bottom and top edges and no flux through the tubes and side walls. The velocity follows from the pressure gradient.
- **Heat transport**: the steady advection–diffusion equation $$-\nabla\cdot(\lambda\nabla T) + \rho c\,\boldsymbol\beta\cdot\nabla T = 0$$, with the tube walls at the water temperature (42 °C), the air inlet at 21 °C and insulated side and top edges. Both problems use linear (P1) triangular elements, with numerical stabilisation for the advective term.
- **Transient**: implicit Euler, $$(M + D\,\Delta t)\,T^{k+1} = M\,T^k + b^{k+1}\Delta t$$, starting from the steady solution, with time-dependent Dirichlet conditions on the tubes.

<figure>
  <img src="images/domain-bcs.png" alt="Rectangular domain with six staggered holes; Dirichlet conditions on the tubes and on the inlet edge, Neumann conditions on the other edges">
  <figcaption>Domain and boundary conditions of the temperature problem: Dirichlet on the tubes and the air inlet, Neumann (insulated) elsewhere.</figcaption>
</figure>

<figure>
  <img src="images/mesh.png" alt="Unstructured triangular mesh of the heat exchanger section around the six tubes">
  <figcaption>Unstructured triangular mesh, about 5,650 nodes.</figcaption>
</figure>

## Results

The air enters cold at the bottom and heats up quickly around the first tubes. Because the side and top edges are insulated, the air leaves the section at practically the water temperature.

<figure>
  <img src="images/temperature-steady.png" alt="3D surface of the steady temperature over the section, rising from the inlet temperature to the tube temperature">
  <figcaption>Steady temperature field over the section: from 294 K at the air inlet to the 315 K of the tubes.</figcaption>
</figure>

For the transient, the water temperature was held at 315 K, dropped to 278 K after 1000 minutes and raised to 300 K after 2000 minutes. The mean air temperature in the middle of the section follows each step with a lag of several hundred minutes: after the second step it is still about 3 K below the new water temperature at the end of the simulation.

<figure>
  <img src="images/transient-response.png" alt="Water temperature steps and the delayed response of the mean air temperature over 3000 minutes">
  <figcaption>Step changes of the water temperature (red) and response of the mean air temperature on the mid-line of the section (blue).</figcaption>
</figure>

## My role

Simone Kodra and I developed the numerical model, working closely together. I set up the domain, the mesh and the boundary conditions and wrote the steady flow and temperature solution; Simone wrote the transient part. Sergio Baldo and Michele Blundo wrote the report.

## Limitations

The flow is a potential (Darcy-type) flow rather than a solution of the Navier–Stokes equations, and the velocity is normalised and scaled before entering the transport equation. The results show the qualitative behaviour of the exchanger, not its actual performance.

## What I learned

How the parts of a finite-element code fit together, from mesh and assembly to boundary conditions and time integration, and why advection-dominated transport needs stabilisation.

<p class="note">Group project with Simone Kodra, Sergio Baldo and Michele Blundo, Numerical Modelling course, Politecnico di Torino. The code uses the Mesh Toolbox of Prof. Paolo Bardella, provided with the course and not included here. The heat-exchanger render is my own, from an earlier thermodynamics project.</p>
