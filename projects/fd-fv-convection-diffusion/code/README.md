# Finite-difference and finite-volume discretisation of convection–diffusion — MATLAB code

MATLAB code for Report 1 of the course 41317 Computational Fluid Dynamics at the Technical University of Denmark (DTU), spring 2026.
Project page: https://giuliolasala.github.io/projects/fd-fv-convection-diffusion/

Part I: finite-difference (FD) stencils, convergence tests on 1D and 2D grids, and a Poiseuille flow linear system.
Part II: a 2D finite-volume (FV) solver for steady convection–diffusion in a unit square, with central (CDS) and upwind (UDS) convection, and the three test problems of the report.

## Structure

| Folder | Content |
|---|---|
| `part_1/E221/` | `E221_FD_EvenGrid.m`: derivative convergence on an even grid; `fdcoeff_1d_evengrid.m`: FD weights for a stencil with `a` points left and `b` right |
| `part_1/E222/` | `E222_FD_GeneralGrid.m`: derivative convergence on a clustered grid; `fdcoeff_1d_generalgrid.m`: FD weights on a general grid |
| `part_1/E223/` | `E223_FD2D_StructuredGrid.m`: mixed derivative on a structured grid; `diffmatrix_1d_uniform.m`, `diffmatrix_1d_general.m`: 1D differentiation matrices |
| `part_1/E241/` | `E241_PoiseuilleFlow.m`: Poiseuille flow as a linear system, error vs N |
| `part_2/solver/` | FV solver: `FiniteVolumeConvectionDiffusion2D.m` (main script, runs one case), `FVconvdiff2D_preprocess.m` (assembly of A and s), `FVconvdiff2D_solver.m` (linear solve: direct, Jacobi, Gauss–Seidel, SOR), `FVconvdiff2D_postprocess.m` (wall fluxes and heat balance), `FVconvdiff2D_print_plot.m` (figures) |
| `part_2/problems/` | Drivers for the report: `FVconvdiff2D_Problem1a.m` (uniform flow, convergence), `FVconvdiff2D_Problem2a.m` (corner flow, heat balance and west-wall flux vs mesh), `FVconvdiff2D_Problem2b.m` (west-wall flux vs Péclet number) |
| `common_functions/` | Helper functions provided by the course (see Credits) |

## How to run

Open MATLAB in the `code/` folder. Each script adds the folders it needs to the path and creates its own output folder on the first run.

```matlab
cd part_1/E221;  E221_FD_EvenGrid            % FD derivative convergence
cd ../E222;      E222_FD_GeneralGrid         % clustered grid
cd ../E223;      E223_FD2D_StructuredGrid    % 2D mixed derivative
cd ../E241;      E241_PoiseuilleFlow         % Poiseuille flow

cd ../../part_2/problems
FVconvdiff2D_Problem1a                       % verification against the 1D exact solution
FVconvdiff2D_Problem2a                       % corner flow, heat balance, west-wall flux
FVconvdiff2D_Problem2b                       % Péclet sweep up to 1e8 (UDS, n = 25, 50, 100)
```

A single 2D case can be run from `part_2/solver/FiniteVolumeConvectionDiffusion2D.m`, which is the script used during development.

Generated figures and data go to `plot/` and `output/` folders created by the scripts. They are not part of the repository.

## Benchmark data (not included)

`FiniteVolumeConvectionDiffusion2D.m` can compare a case against stored benchmark files (`Benchmark_n5_Pe7_problem*_FV*-cds.mat`). These files were provided by the course and are not included here. The comparison is off by default (`runBenchmark = false`). To use it, put the course files in `part_2/data/benchmark/` and set `runBenchmark = true`.

## Requirements

MATLAB, without additional toolboxes (the linear systems use the built-in backslash operator and sparse matrices).
The code was developed and run in MATLAB for the report; it was not re-run for this website.

## Credits

The files in `common_functions/` (`MYpolyval.m`, `WLSpolyfit.m`, `PlotToFileColorPDF.m`) were provided by Prof. Harry B. Bingham (DTU) for course 41317. They are included only so that the code runs.
All other files were written by Giulio La Sala.
