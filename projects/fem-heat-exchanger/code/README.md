# FEM model of a staggered-tube heat exchanger: MATLAB code

MATLAB code for the group project of the course Numerical Modelling (01NMFQD), Politecnico di Torino, A.Y. 2024/2025.
Project page: https://giuliolasala.github.io/projects/fem-heat-exchanger/

Authors: Giulio La Sala, Simone Kodra, Sergio Baldo, Michele Blundo.

## What the script does

`heat_exchanger_fem.m` is a single script in three parts:

1. **Pressure and velocity**: the air flow through a 2D section with six staggered tubes is modelled as a Darcy-type flow. The pressure solves a Laplace equation with the inlet and outlet pressures imposed, and the velocity is its negative gradient.
2. **Steady temperature**: advection–diffusion of temperature with the tube walls at the water temperature, the air inlet temperature on the bottom edge and insulated side and top edges, using the stabilised P1 finite elements of the course toolbox.
3. **Transient**: implicit Euler integration from the steady solution, with step changes of the tube temperature, tracking the mean temperature on the horizontal mid-line of the section.

## Requirements

The script uses the Mesh Toolbox by Prof. Paolo Bardella (Politecnico di Torino), version 2025.1, provided with the course (`regions`, `boundaries`, `mesh2D`, `FemAssembler`). The toolbox is course material and is not redistributed here: the script runs only with the toolbox on the MATLAB path.

## Notes

- Geometry and physical values are those of the course assignment. The velocity is normalised and scaled before entering the transport equation, so the results are qualitative.
- Two node indices in the transient loop correct a local spike on the generated mesh; they must be updated if the mesh changes.
