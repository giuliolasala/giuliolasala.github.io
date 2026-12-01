---
layout: project
title: Vortex-induced vibration of two cylinders in tandem
summary: 2D unsteady CFD in STAR-CCM+ of an elastically mounted cylinder vibrating in the wake interaction with a fixed downstream cylinder, comparing mesh morphing and overset meshes for two gap sizes.
card: Lock-in of a spring-mounted cylinder near a fixed one, solved with mesh morphing and with overset meshes.
context: DTU · 41316 Advanced CFD
date_label: September 2025
team: Group of 4, with Riccardo Padoan, Valentino Radrizzani and Valentino Rossi
tools: [STAR-CCM+, DFBI, Mesh morphing, Overset mesh]
order: 4
cover: images/cover-viv-wake.png
math: true
category: cfd
key_result: "Smaller gap, stronger lock-in: a mean amplitude of about 1.3D at S = 0.25D against 0.6D at S = 1.5D."
---


## Problem

Two circular cylinders sit in tandem in a uniform flow at $$Re = 1000$$. The upstream one is mounted on a linear spring and free to move across the flow; the downstream one is fixed. The study looked at how strongly the upstream cylinder vibrates for two gaps, $$S = 1.5D$$ and $$S = 0.25D$$, and how the choice of moving-mesh technique, morphing or overset, affects the answer.

## Setup

- 2D, incompressible, laminar, unsteady flow; mass ratio $$m^* = 4/\pi$$.
- Polyhedral mesh with prism layers on the cylinders and two wake refinement zones; time step chosen to keep the Courant number below 5.
- Body motion with DFBI and one translational degree of freedom, either by **morphing** the mesh around the moving cylinder or by moving an **overset** patch over a fixed background mesh.
- The spring stiffness was tuned for resonance: a first run with both cylinders fixed gave a shedding frequency of 0.186 Hz, hence $$k = (2\pi f_n)^2 m = 1.37$$ N/m.

<figure>
  <img src="images/mesh-morphing.png" alt="Polyhedral mesh around the two cylinders with refinement regions in the wake">
  <figcaption>Mesh for the morphing approach, with near-wake and far-wake refinement.</figcaption>
</figure>

<figure>
  <img src="images/mesh-overset.png" alt="Background mesh and overset region around the upstream cylinder">
  <figcaption>Background mesh with the overset region around the moving cylinder (blue).</figcaption>
</figure>

## Results

At $$S = 1.5D$$ a clear von Kármán street forms behind the upstream cylinder and the downstream one sits largely in its shelter. At $$S = 0.25D$$ the shear layers interact inside the gap and the wake hits the downstream body directly, producing a more energetic and irregular near wake.

<figure>
  <img src="images/velocity-morphing-s150.png" alt="Velocity field with a regular vortex street behind the two cylinders at gap 1.5 diameters">
  <figcaption>Velocity field, morphing mesh, S = 1.5D.</figcaption>
</figure>

<figure>
  <img src="images/velocity-morphing-s025.png" alt="Velocity field with an irregular, energetic wake at gap 0.25 diameters">
  <figcaption>Velocity field, morphing mesh, S = 0.25D.</figcaption>
</figure>

The cylinder locks in with the vortex shedding and settles into a large quasi-periodic motion. The smaller gap couples the bodies more strongly and gives the larger response: a mean amplitude of about 1.3D against 0.6D with morphing (1.2D and 0.5D with overset).

<figure>
  <img src="images/body-motion-morphing.png" alt="Vertical displacement of the upstream cylinder against time for the two gaps">
  <figcaption>Displacement of the upstream cylinder for the two gaps (morphing mesh).</figcaption>
</figure>

**Morphing or overset?** Both worked at $$S = 1.5D$$. Morphing gave smoother force histories, while overset introduced small irregularities from the donor–acceptor interpolation at the patch boundary. At $$S = 0.25D$$ the overset patch overlapped the background mesh too much in the narrow gap and became unreliable. Overset was cheaper per time step (about 2 s), while morphing slowed down at the small gap.

<figure>
  <img src="images/overset-cell-types-v2.png" alt="Overset cell types near the interface: active, acceptor and inactive cells">
  <figcaption>Overset cell types near the interface: active cells, a band of acceptor cells and inactive cells after hole cutting.</figcaption>
</figure>

<figure>
  <img src="images/solver-time.png" alt="Solver elapsed time per time step for morphing and overset at the two gaps">
  <figcaption>Wall-clock time per time step for the four cases.</figcaption>
</figure>

## My role

I carried out the simulation work: geometry and meshes, the morphing and overset setups, the spring tuning, all the runs and the post-processing. Riccardo Padoan wrote the report from these results.

## Limitations

2D laminar simulations at Re = 1000 with a single mass ratio: three-dimensional effects and wake turbulence are not captured, and the overset results at the small gap are not reliable.

## What I learned

The two techniques are complementary: overset suits large, smooth displacements and keeps mesh quality, while morphing remains more reliable when bodies are very close and the flow passages are narrow.

<p class="note">Group project, DTU course 41316, with Riccardo Padoan, Valentino Radrizzani and Valentino Rossi. Simulations in Siemens STAR-CCM+; simulation files are not available.</p>
