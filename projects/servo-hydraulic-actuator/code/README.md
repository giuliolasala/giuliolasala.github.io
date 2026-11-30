# Servo-hydraulic actuator for vehicle dynamic testing: MATLAB code

MATLAB scripts for Report 2 of the course 41563 Fluid Power and Motion Control at the Technical University of Denmark (DTU), spring 2026.
Project page: https://giuliolasala.github.io/projects/servo-hydraulic-actuator/

Author: Giulio La Sala (individual project).

## Structure

| Script | Content |
|---|---|
| `SCRIPT/report_2_part_1a.m` | Servo-valve model: second-order state-space model from catalogue data, step and frequency response |
| `SCRIPT/report_2_part_1b.m` | MOOG 79 series valves: open-loop comparison of eight cases, pole-placement control for rise time and overshoot |
| `SCRIPT/report_2_part_2a.m` | Nonlinear hydraulic cylinder: operating points, nonlinear and linearised transients, valve coefficients |
| `SCRIPT/report_2_part_2b.m` | Cylinder coupled to the servo valve: catalogue cylinders, eigenvalue sweeps on area, stroke and supply pressure, step and sinusoidal responses |
| `SCRIPT/report_2_part_3.m` | PD and full-state LQR control of the coupled actuator, tracking of sinusoidal references |
| `SCRIPT/report_2_part_4.m` | Quarter-car payload: 8-state actuator–payload model, PD and LQR control, frequency response and voltage limit |

## How to run

Run the scripts in order from the `SCRIPT/` folder, because each part loads results saved by the previous ones:

```matlab
report_2_part_1a
report_2_part_1b
report_2_part_2a
report_2_part_2b
report_2_part_3
report_2_part_4
```

Each script creates `FIGURES/` and `DATAS/` next to `SCRIPT/` and saves its figures and results there. These generated folders are not part of the repository.

## Notes

Servo-valve and cylinder parameters come from public MOOG and Bosch Rexroth catalogues, as used in the course assignment. Requires MATLAB with the Control System Toolbox (`ss`, `bode`, `place`, `lqr`).
