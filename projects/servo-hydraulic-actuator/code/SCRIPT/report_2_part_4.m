%% REPORT 2 - PART IV
% Quarter-Car Payload Coupling and Control of the Servo-Hydraulic Cylinder
%
% Author: Giulio La Sala
%
% The script loads the selected linearized servo-hydraulic actuator model
% from Part II(b), computes the natural frequencies of a 2-DOF quarter-car
% model, extends the actuator model to include a mounted car-body payload,
% and designs new controllers directly on the resulting 8-state system.
%
% Selected system from Part II(b), Task 4A:
%     p_s      = 210 bar
%     Cylinder = Rexroth CGH1 125/70
%     Valve    = 79-2XXX Standard - 10%
%
% Original 6-state actuator model:
%     X6 = [Dp1; Dp2; Dxp; Dvp; Dxv; Dvv]
%
% Extended 8-state actuator-payload model:
%     X8 = [Dp1; Dp2; Dxp; Dvp; Dxv; Dvv; Dxa; Dva]
%
% where:
%     xp = hydraulic piston displacement
%     xa = equivalent vertical displacement of the mounted car body
%
% The actuator/test-rig mass mp and the reduced car-body payload mass ma
% are kept as two separate dynamic masses. The static mass used to update
% the operating pressure estimate is:
%
%     m_static = mp + ma
%
% while the dynamic equations use mp and ma separately.
%
% Task 1:
%     A complete 2-DOF quarter-car model is used to compute the ride and
%     wheel-hop natural frequencies.
%
% Task 2:
%     The 6-state servo-hydraulic actuator model is extended to an 8-state
%     actuator-payload model. A new piston-displacement PD controller and
%     two new full-state LQR controllers are designed directly on this
%     8-state model.
%
% Task 3:
%     The valve alone, unloaded piston, loaded piston, quarter-car-frequency
%     excitation, and frequency-response attenuation are analysed.
%
% Main outputs:
%     1. Quarter-car parameter and modal tables
%     2. Loaded 8-state actuator-payload model
%     3. New 8-state PD controller data
%     4. New 8-state LQR controller data
%     5. Open-loop and closed-loop eigenvalue figures
%     6. Time-domain response figures for unloaded and loaded cases
%     7. Frequency-response and attenuation figures
%     8. MAT-files and CSV tables for all tasks

clear; clc; close all;

%% 1. Project paths

script_path = fileparts(mfilename('fullpath'));
root_path   = fileparts(script_path);

data_part2b_path = fullfile(root_path, 'DATAS', 'PART 2B');
data_part3_path  = fullfile(root_path, 'DATAS', 'PART 3');
data_part4_path  = fullfile(root_path, 'DATAS', 'PART 4');
figure_path      = fullfile(root_path, 'FIGURES', 'PART 4');

if ~exist(data_part4_path, 'dir')
    mkdir(data_part4_path);
end

if ~exist(figure_path, 'dir')
    mkdir(figure_path);
end

%% 2. Graphic defaults

set(groot, 'DefaultTextInterpreter', 'none');
set(groot, 'DefaultLegendInterpreter', 'none');
set(groot, 'DefaultAxesFontName',   'Courier New');
set(groot, 'DefaultTextFontName',   'Courier New');
set(groot, 'DefaultLegendFontName', 'Courier New');
set(groot, 'DefaultAxesFontWeight', 'bold');
set(groot, 'DefaultTextFontWeight', 'bold');

fprintf('\nREPORT 2 - PART IV\n');
fprintf('Quarter-car payload coupling and control of the servo-hydraulic cylinder\n');

%% 3. Load selected linearized system from Part II(b)

part2b_task4A_file = fullfile(data_part2b_path, ...
    'part2b_task4A_linearized_step_response.mat');

if ~isfile(part2b_task4A_file)
    error('Part II(b) Task 4A file not found:\n%s', part2b_task4A_file);
end

load(part2b_task4A_file, 'task4A_linearized_data');

A6 = task4A_linearized_data.A_lin;
B6 = task4A_linearized_data.B_lin;
par = task4A_linearized_data.par;

ps_bar     = task4A_linearized_data.ps_bar;
ps_Pa      = task4A_linearized_data.ps_Pa;
cyl_name   = string(task4A_linearized_data.cylinder);
valve_name = string(task4A_linearized_data.valve);

A1  = task4A_linearized_data.A1;
A2  = task4A_linearized_data.A2;
V10 = task4A_linearized_data.V10;
V20 = task4A_linearized_data.V20;

P10_original = task4A_linearized_data.P10;
P20_original = task4A_linearized_data.P20;
L_selected   = task4A_linearized_data.L_task4;

u_max = 10;

fprintf('\nSelected system from Part II(b)\n');
fprintf('Supply pressure p_s = %.1f bar\n', ps_bar);
fprintf('Cylinder            = %s\n', cyl_name);
fprintf('Valve               = %s\n', valve_name);
fprintf('Stroke L            = %.3f m\n', L_selected);
fprintf('A1                  = %.6e m^2\n', A1);
fprintf('A2                  = %.6e m^2\n', A2);
fprintf('V10                 = %.6e m^3\n', V10);
fprintf('V20                 = %.6e m^3\n', V20);
fprintf('Original P10        = %.6f bar\n', P10_original/1e5);
fprintf('Original P20        = %.6f bar\n', P20_original/1e5);
fprintf('Original mass m     = %.3f kg\n', par.m);

%% 4. Task 1 quarter-car parameters

qc = struct();
qc.m_u = 38;
qc.m_s = 395;
qc.k_t = 290000;
qc.k_s = 29300;
qc.c_t = 3100;
qc.c_s = 3000;

mp = par.m;
ma = qc.m_s;

m_static = mp + ma;
m_total_represented = mp + ma;

ka = qc.k_s;
da = qc.c_s;

fprintf('\nTask 1 quarter-car parameters\n');
fprintf('m_u = %.3f kg\n', qc.m_u);
fprintf('m_s = %.3f kg\n', qc.m_s);
fprintf('k_t = %.3e N/m\n', qc.k_t);
fprintf('k_s = %.3e N/m\n', qc.k_s);
fprintf('c_t = %.3e N/(m/s)\n', qc.c_t);
fprintf('c_s = %.3e N/(m/s)\n', qc.c_s);
fprintf('m_p = %.3f kg\n', mp);
fprintf('m_a = %.3f kg\n', ma);
fprintf('m_static = %.3f kg\n', m_static);
fprintf('k_a = %.3e N/m\n', ka);
fprintf('d_a = %.3e N/(m/s)\n', da);

Parameter = [ ...
    "Unsprung mass"; ...
    "Sprung mass"; ...
    "Tyre stiffness"; ...
    "Suspension stiffness"; ...
    "Tyre damping"; ...
    "Suspension damping"; ...
    "Reduced payload mass"; ...
    "Actuator/test-rig mass"; ...
    "Static mass for operating point"; ...
    "Total represented moving mass"; ...
    "Coupling stiffness"; ...
    "Coupling damping"];

Symbol = [ ...
    "m_u"; ...
    "m_s"; ...
    "k_t"; ...
    "k_s"; ...
    "c_t"; ...
    "c_s"; ...
    "m_a = m_s"; ...
    "m_p"; ...
    "m_static = m_p + m_a"; ...
    "m_p + m_a"; ...
    "k_a = k_s"; ...
    "d_a = c_s"];

Value = [qc.m_u; qc.m_s; qc.k_t; qc.k_s; qc.c_t; qc.c_s; ...
    ma; mp; m_static; m_total_represented; ka; da];

Unit = ["kg"; "kg"; "N/m"; "N/m"; "N/(m/s)"; "N/(m/s)"; ...
    "kg"; "kg"; "kg"; "kg"; "N/m"; "N/(m/s)"];

Source = [ ...
    "Literature quarter-car parameter set"; ...
    "Literature quarter-car parameter set"; ...
    "Literature quarter-car parameter set"; ...
    "Literature quarter-car parameter set"; ...
    "Literature quarter-car parameter set"; ...
    "Literature quarter-car parameter set"; ...
    "Reduced model assumption from sprung mass"; ...
    "Part II(b) servo-hydraulic model"; ...
    "Derived from m_p + m_a"; ...
    "Derived from m_p + m_a"; ...
    "Reduced coupling from suspension stiffness"; ...
    "Reduced coupling from suspension damping"];

QuarterCarParameterTable = table(Parameter, Symbol, Value, Unit, Source);

disp(' ');
disp('Task 1 quarter-car parameter table');
disp(QuarterCarParameterTable);

%% 5. Task 1 complete 2-DOF quarter-car natural frequencies

M_qc = [qc.m_u 0; 0 qc.m_s];
C_qc = [qc.c_t + qc.c_s, -qc.c_s; -qc.c_s, qc.c_s];
K_qc = [qc.k_t + qc.k_s, -qc.k_s; -qc.k_s, qc.k_s];

[Phi_undamped, Omega2] = eig(K_qc, M_qc);
omega_n_qc = sqrt(diag(Omega2));
[omega_n_qc, idx_sort] = sort(real(omega_n_qc), 'ascend');
Phi_undamped = Phi_undamped(:,idx_sort);
f_n_qc = omega_n_qc/(2*pi);

for i = 1:size(Phi_undamped,2)
    Phi_undamped(:,i) = Phi_undamped(:,i)/max(abs(Phi_undamped(:,i)));
    [~, idx_dom] = max(abs(Phi_undamped(:,i)));
    if Phi_undamped(idx_dom,i) < 0
        Phi_undamped(:,i) = -Phi_undamped(:,i);
    end
end

A_qc_damped = [zeros(2), eye(2); -M_qc\K_qc, -M_qc\C_qc];
lambda_qc_damped = eig(A_qc_damped);
QuarterCarDampedEigenTable = eigen_table(lambda_qc_damped);

ModeIndex = (1:numel(f_n_qc)).';
ModeName = strings(numel(f_n_qc),1);
if numel(f_n_qc) >= 1
    ModeName(1) = "Ride mode";
end
if numel(f_n_qc) >= 2
    ModeName(2) = "Wheel-hop mode";
end

QuarterCarModeTable = table( ...
    ModeIndex, ...
    ModeName, ...
    omega_n_qc(:), ...
    f_n_qc(:), ...
    Phi_undamped(1,:).', ...
    Phi_undamped(2,:).', ...
    'VariableNames', { ...
        'ModeIndex', ...
        'ModeName', ...
        'Omega_n_rad_s', ...
        'Frequency_Hz', ...
        'ModeShape_xu', ...
        'ModeShape_xs'});

disp(' ');
disp('Task 1 undamped quarter-car natural frequencies');
disp(QuarterCarModeTable);

disp(' ');
disp('Task 1 damped quarter-car eigenvalues');
disp(QuarterCarDampedEigenTable);

%% 6. Task 1 plot - quarter-car undamped mode shapes

fig_modes = figure('Color','w');
hold on; box on;

mode_x = [1 2];
for i = 1:size(Phi_undamped,2)
    plot(mode_x, Phi_undamped(:,i), ...
        'o--', ...
        'LineWidth', 1.6, ...
        'MarkerSize', 7, ...
        'DisplayName', sprintf('%s, f_n = %.3f Hz', ModeName(i), f_n_qc(i)));
end

xlim([0.8 2.2]);
ylim([-0.5 1.5]);
xticks([1 2]);
xticklabels({'Unsprung mass x_u','Sprung mass x_s'});
xlabel('Quarter-car coordinate', 'Interpreter','tex');
ylabel('Normalized mode shape [-]', 'Interpreter','tex');
title('Undamped quarter-car mode shapes', 'Interpreter','tex');
legend('Location','best', 'Interpreter','tex');

file_modes = fullfile(figure_path, 'fig_4_01_task1_quarter_car_mode_shapes.pdf');
disable_interactivity(fig_modes);
exportgraphics(fig_modes, file_modes, 'ContentType','vector');

fprintf('\nQuarter-car mode shape figure saved\n%s\n', file_modes);

%% 7. Task 2 loaded operating point and valve coefficients

dp_floor = 1e3;
xv0_lin  = 0.10 * par.k_v * u_max;

P10_loaded = (ps_Pa + m_static*par.g/A1)/2;
P20_loaded = (ps_Pa - m_static*par.g/A2)/2;

if P20_loaded <= dp_floor
    warning('Loaded P20 is close to zero or negative. Applying pressure floor.');
    P20_loaded = dp_floor;
end

dp1_ref_loaded = max(ps_Pa - P10_loaded, dp_floor);
dp2_ref_loaded = max(P20_loaded, dp_floor);

Kq1_loaded = par.Cq * par.w * sqrt((2/par.rho) * dp1_ref_loaded);
Kq2_loaded = par.Cq * par.w * sqrt((2/par.rho) * dp2_ref_loaded);

Kc1_loaded = par.Cq * par.w * xv0_lin / ...
    (2 * sqrt(par.rho * dp1_ref_loaded));
Kc2_loaded = par.Cq * par.w * xv0_lin / ...
    (2 * sqrt(par.rho * dp2_ref_loaded));

fprintf('\nTask 2 loaded operating point\n');
fprintf('m_static       = %.3f kg\n', m_static);
fprintf('P10_loaded     = %.6f bar\n', P10_loaded/1e5);
fprintf('P20_loaded     = %.6f bar\n', P20_loaded/1e5);
fprintf('dp1_ref_loaded = %.6f bar\n', dp1_ref_loaded/1e5);
fprintf('dp2_ref_loaded = %.6f bar\n', dp2_ref_loaded/1e5);
fprintf('Kq1_loaded     = %.6e (m^3/s)/m\n', Kq1_loaded);
fprintf('Kq2_loaded     = %.6e (m^3/s)/m\n', Kq2_loaded);
fprintf('Kc1_loaded     = %.6e (m^3/s)/Pa\n', Kc1_loaded);
fprintf('Kc2_loaded     = %.6e (m^3/s)/Pa\n', Kc2_loaded);

OperatingPointLoadedTable = table( ...
    m_static, ...
    P10_loaded/1e5, ...
    P20_loaded/1e5, ...
    dp1_ref_loaded/1e5, ...
    dp2_ref_loaded/1e5, ...
    Kq1_loaded, ...
    Kq2_loaded, ...
    Kc1_loaded, ...
    Kc2_loaded, ...
    'VariableNames', { ...
        'm_static_kg', ...
        'P10_loaded_bar', ...
        'P20_loaded_bar', ...
        'dp1_ref_loaded_bar', ...
        'dp2_ref_loaded_bar', ...
        'Kq1_loaded_m3_s_m', ...
        'Kq2_loaded_m3_s_m', ...
        'Kc1_loaded_m3_s_Pa', ...
        'Kc2_loaded_m3_s_Pa'});

disp(' ');
disp('Task 2 loaded operating point table');
disp(OperatingPointLoadedTable);

%% 8. Task 2 build 8-state servo-hydraulic + payload model

A8_open = zeros(8,8);
B8      = zeros(8,1);

A8_open(1,1) = -par.beta*Kc1_loaded/V10;
A8_open(1,4) = -par.beta*A1/V10;
A8_open(1,5) =  par.beta*Kq1_loaded/V10;

A8_open(2,2) = -par.beta*Kc2_loaded/V20;
A8_open(2,4) =  par.beta*A2/V20;
A8_open(2,5) = -par.beta*Kq2_loaded/V20;

A8_open(3,4) = 1;

A8_open(4,1) =  A1/mp;
A8_open(4,2) = -A2/mp;
A8_open(4,3) = -(par.Kf + ka)/mp;
A8_open(4,4) = -(par.Df + da)/mp;
A8_open(4,7) =  ka/mp;
A8_open(4,8) =  da/mp;

A8_open(5,6) = 1;
A8_open(6,5) = -par.omega_v^2;
A8_open(6,6) = -2*par.zeta*par.omega_v;
B8(6) = par.omega_v^2*par.k_v;

A8_open(7,8) = 1;
A8_open(8,3) =  ka/ma;
A8_open(8,4) =  da/ma;
A8_open(8,7) = -ka/ma;
A8_open(8,8) = -da/ma;

disp(' ');
disp('Task 2 updated A8 matrix');
disp(A8_open);

disp(' ');
disp('Task 2 updated B8 matrix');
disp(B8);

%% 9. Task 2 open-loop eigenvalue analysis

lambda8_open = eig(A8_open);
OpenLoopEigenTable8 = eigen_table(lambda8_open);

fprintf('\nTask 2 open-loop 8-state eigenvalues\n');
disp(OpenLoopEigenTable8);
fprintf('Open-loop max real(lambda) = %.6e rad/s\n', max(real(lambda8_open)));

if all(real(lambda8_open) < 0)
    fprintf('Open-loop stability check: stable.\n');
else
    fprintf('WARNING: Open-loop system has at least one unstable pole.\n');
end

OpenLoopModeInterpretation = classify_8state_modes(lambda8_open, par.omega_v, f_n_qc);

disp(' ');
disp('Task 2 open-loop modal interpretation');
disp(OpenLoopModeInterpretation);

%% 10. Task 2 PD feedback design on 8-state model

fprintf('\nTask 2 PD feedback design on 8-state system\n');

voltage_fraction_PD = 0.80;
Dxp_ref_gain_PD = 5e-3;
Dvp_ref_gain_PD = 50e-3;

GP_scale_PD = voltage_fraction_PD*u_max / Dxp_ref_gain_PD;
GD_scale_PD = voltage_fraction_PD*u_max / Dvp_ref_gain_PD;

fprintf('\nPD gain scaling\n');
fprintf('Reference displacement perturbation = %.3f mm\n', Dxp_ref_gain_PD*1e3);
fprintf('Reference velocity perturbation     = %.3f mm/s\n', Dvp_ref_gain_PD*1e3);
fprintf('Voltage fraction used for scaling   = %.2f\n', voltage_fraction_PD);
fprintf('G_P scale = %.6e V/m\n', GP_scale_PD);
fprintf('G_D scale = %.6e V/(m/s)\n', GD_scale_PD);

N_gain_PD = 121;
gain_index_PD = linspace(-1.5, 1.5, N_gain_PD);

SweepPD8 = struct([]);
SweepPD8(1).name   = 'P-only';
SweepPD8(1).GP_vec = gain_index_PD * GP_scale_PD;
SweepPD8(1).GD_vec = zeros(size(gain_index_PD));

SweepPD8(2).name   = 'D-only';
SweepPD8(2).GP_vec = zeros(size(gain_index_PD));
SweepPD8(2).GD_vec = gain_index_PD * GD_scale_PD;

SweepPD8(3).name   = 'PD-combined';
SweepPD8(3).GP_vec = gain_index_PD * GP_scale_PD;
SweepPD8(3).GD_vec = gain_index_PD * GD_scale_PD;

nSweepPD8 = numel(SweepPD8);
ModeOpenPD8 = dominant_pd_mode(lambda8_open, par.omega_v);
AllPD8Results = [];

for is = 1:nSweepPD8

    fprintf('\nPD gain sweep: %s\n', SweepPD8(is).name);

    SweepPD8(is).lambda_all = cell(N_gain_PD,1);
    SweepPD8(is).stable = false(N_gain_PD,1);
    SweepPD8(is).physically_admissible = false(N_gain_PD,1);
    SweepPD8(is).max_real = NaN(N_gain_PD,1);
    SweepPD8(is).mode_sigma = NaN(N_gain_PD,1);
    SweepPD8(is).mode_freq_Hz = NaN(N_gain_PD,1);
    SweepPD8(is).mode_zeta = NaN(N_gain_PD,1);
    SweepPD8(is).u_est = NaN(N_gain_PD,1);
    SweepPD8(is).score = NaN(N_gain_PD,1);

    for i = 1:N_gain_PD

        GP = SweepPD8(is).GP_vec(i);
        GD = SweepPD8(is).GD_vec(i);

        G_PD8_i = [0 0 GP GD 0 0 0 0];
        A8_PD_i = A8_open - B8*G_PD8_i;
        lambda_i = eig(A8_PD_i);
        ModePD_i = dominant_pd_mode(lambda_i, par.omega_v);

        SweepPD8(is).lambda_all{i} = lambda_i;
        SweepPD8(is).stable(i) = all(real(lambda_i) < 0);
        SweepPD8(is).max_real(i) = max(real(lambda_i));
        SweepPD8(is).mode_sigma(i) = ModePD_i.sigma;
        SweepPD8(is).mode_freq_Hz(i) = ModePD_i.freq_Hz;
        SweepPD8(is).mode_zeta(i) = ModePD_i.zeta;
        SweepPD8(is).u_est(i) = abs(GP)*Dxp_ref_gain_PD + abs(GD)*Dvp_ref_gain_PD;
        SweepPD8(is).physically_admissible(i) = SweepPD8(is).u_est(i) <= u_max;

        if SweepPD8(is).stable(i) && SweepPD8(is).physically_admissible(i)

            sigma_improvement = ModeOpenPD8.sigma - ModePD_i.sigma;
            zeta_improvement  = ModePD_i.zeta - ModeOpenPD8.zeta;

            if isfinite(ModePD_i.freq_Hz) && isfinite(ModeOpenPD8.freq_Hz) && ModeOpenPD8.freq_Hz > 0
                freq_ratio = ModePD_i.freq_Hz / ModeOpenPD8.freq_Hz;
                freq_penalty = abs(freq_ratio - 1);
            else
                freq_penalty = 0;
            end

            SweepPD8(is).score(i) = sigma_improvement + 20*zeta_improvement - 5*freq_penalty;

        else

            SweepPD8(is).score(i) = -Inf;

        end

        AllPD8Results = [AllPD8Results; ...
            is, i, gain_index_PD(i), GP, GD, ...
            SweepPD8(is).stable(i), ...
            SweepPD8(is).physically_admissible(i), ...
            SweepPD8(is).max_real(i), ...
            SweepPD8(is).mode_sigma(i), ...
            SweepPD8(is).mode_freq_Hz(i), ...
            SweepPD8(is).mode_zeta(i), ...
            SweepPD8(is).u_est(i), ...
            SweepPD8(is).score(i)];

    end
end

PD8GainSweepTable = array2table(AllPD8Results, ...
    'VariableNames', { ...
        'SweepIndex', ...
        'GainIndexNumber', ...
        'GainIndex', ...
        'GP_V_per_m', ...
        'GD_V_per_m_s', ...
        'Stable', ...
        'Physically_admissible', ...
        'Max_real_lambda_rad_s', ...
        'Selected_mode_sigma_rad_s', ...
        'Selected_mode_frequency_Hz', ...
        'Selected_mode_zeta', ...
        'Estimated_voltage_V', ...
        'Score'});

disp(' ');
disp('Task 2 PD gain-sweep summary');
disp(PD8GainSweepTable);

valid_pd8_idx = ...
    PD8GainSweepTable.Stable == true & ...
    PD8GainSweepTable.Physically_admissible == true & ...
    isfinite(PD8GainSweepTable.Score);

if ~any(valid_pd8_idx)

    warning(['No stable voltage-limited 8-state PD gain was found. ', ...
        'Selecting open-loop equivalent gains.']);

    selected_pd8_sweep_idx = 1;
    selected_pd8_gain_idx = find(abs(gain_index_PD) == min(abs(gain_index_PD)), 1, 'first');
    best_pd8_score = -Inf;

else

    CandidatePD8Scores = PD8GainSweepTable.Score;
    CandidatePD8Scores(~valid_pd8_idx) = -Inf;
    [best_pd8_score, idx_best_pd8_global] = max(CandidatePD8Scores);
    selected_pd8_sweep_idx = PD8GainSweepTable.SweepIndex(idx_best_pd8_global);
    selected_pd8_gain_idx = PD8GainSweepTable.GainIndexNumber(idx_best_pd8_global);

end

GP_PD8 = SweepPD8(selected_pd8_sweep_idx).GP_vec(selected_pd8_gain_idx);
GD_PD8 = SweepPD8(selected_pd8_sweep_idx).GD_vec(selected_pd8_gain_idx);

G_PD8 = [0 0 GP_PD8 GD_PD8 0 0 0 0];
A8_PD = A8_open - B8*G_PD8;
lambda8_PD = eig(A8_PD);

ModePD8 = dominant_pd_mode(lambda8_PD, par.omega_v);
ModePD8Interpretation = classify_8state_modes(lambda8_PD, par.omega_v, f_n_qc);

fprintf('\nSelected 8-state PD candidate\n');
fprintf('Sweep type: %s\n', SweepPD8(selected_pd8_sweep_idx).name);
fprintf('Gain index: %.6f\n', gain_index_PD(selected_pd8_gain_idx));
fprintf('G_P = %.6e V/m\n', GP_PD8);
fprintf('G_D = %.6e V/(m/s)\n', GD_PD8);
fprintf('G_P and G_D sign convention: unrestricted by sign.\n');
fprintf('Candidate score = %.6e\n', best_pd8_score);
fprintf('Estimated voltage = %.6f V\n', abs(GP_PD8)*Dxp_ref_gain_PD + abs(GD_PD8)*Dvp_ref_gain_PD);
fprintf('max real(lambda) = %.6e rad/s\n', max(real(lambda8_PD)));

if all(real(lambda8_PD) < 0)
    fprintf('Selected 8-state PD stability check: stable.\n');
else
    fprintf('WARNING: selected 8-state PD has at least one unstable pole.\n');
end

PD8SelectedTable = table( ...
    string(SweepPD8(selected_pd8_sweep_idx).name), ...
    gain_index_PD(selected_pd8_gain_idx), ...
    GP_PD8, ...
    GD_PD8, ...
    all(real(lambda8_PD) < 0), ...
    max(real(lambda8_PD)), ...
    ModePD8.sigma, ...
    ModePD8.freq_Hz, ...
    ModePD8.zeta, ...
    abs(GP_PD8)*Dxp_ref_gain_PD + abs(GD_PD8)*Dvp_ref_gain_PD, ...
    best_pd8_score, ...
    'VariableNames', { ...
        'SweepType', ...
        'GainIndex', ...
        'GP_V_per_m', ...
        'GD_V_per_m_s', ...
        'Stable', ...
        'Max_real_lambda_rad_s', ...
        'Selected_mode_sigma_rad_s', ...
        'Selected_mode_frequency_Hz', ...
        'Selected_mode_zeta', ...
        'Estimated_voltage_V', ...
        'Score'});

disp(' ');
disp('Selected 8-state PD table');
disp(PD8SelectedTable);

%% 11. Task 2 full-state LQR design on 8-state model

fprintf('\nTask 2 full-state LQR design on 8-state system\n');

p_ref  = 2.0e6;
xp_ref = 5.0e-3;
vp_ref = 0.10;
xv_ref = 0.5e-3;
vv_ref = 0.50;
xa_ref = 5.0e-3;
va_ref = 0.10;

u_ref_scale = 5;

x_scale = [p_ref; p_ref; xp_ref; vp_ref; xv_ref; vv_ref; xa_ref; va_ref];
Q_base = diag(1./x_scale.^2);
R_base = 1/u_ref_scale^2;

fprintf('\nLQR normalization scales\n');
fprintf('p_ref        = %.3e Pa = %.3f bar\n', p_ref, p_ref/1e5);
fprintf('xp_ref       = %.3e m  = %.3f mm\n', xp_ref, xp_ref*1e3);
fprintf('vp_ref       = %.3e m/s = %.3f mm/s\n', vp_ref, vp_ref*1e3);
fprintf('xv_ref       = %.3e m  = %.3f mm\n', xv_ref, xv_ref*1e3);
fprintf('vv_ref       = %.3e m/s\n', vv_ref);
fprintf('xa_ref       = %.3e m  = %.3f mm\n', xa_ref, xa_ref*1e3);
fprintf('va_ref       = %.3e m/s = %.3f mm/s\n', va_ref, va_ref*1e3);
fprintf('u_ref_scale  = %.3f V\n', u_ref_scale);

n_states = size(A8_open,1);
Sx = diag(x_scale);
A8_s = Sx \ A8_open * Sx;
B8_s = Sx \ B8;

Co_s = ctrb(A8_s, B8_s);
rank_Co = rank(Co_s);

lambda_A8 = eig(A8_open);
tol_rank = 1e-8;
tol_stab = 1e-8;

ModeControllable = false(numel(lambda_A8),1);

for k = 1:numel(lambda_A8)
    lam = lambda_A8(k);
    PBH_matrix = [lam*eye(n_states) - A8_s, B8_s];
    ModeControllable(k) = rank(PBH_matrix, tol_rank) == n_states;
end

UncontrollableLambda = lambda_A8(~ModeControllable);
UncontrollableStable = all(real(UncontrollableLambda) < -tol_stab);
SystemStabilizable = all(ModeControllable | real(lambda_A8) < -tol_stab);

fprintf('\nFull-state controllability check\n');
fprintf('rank(ctrb(A8_s,B8_s)) = %d / %d\n', rank_Co, n_states);

if rank_Co < n_states
    fprintf('Full-state controllability: not fully controllable.\n');
    fprintf('LQR is acceptable if all uncontrollable modes are stable.\n');
else
    fprintf('Full-state controllability: fully controllable.\n');
end

fprintf('\nPBH stabilizability check\n');
for k = 1:numel(lambda_A8)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s | controllable = %d\n', ...
        k, real(lambda_A8(k)), imag(lambda_A8(k)), ModeControllable(k));
end

fprintf('\nNumber of uncontrollable modes = %d\n', numel(UncontrollableLambda));

if SystemStabilizable
    fprintf('Stabilizability check: passed.\n');
else
    warning('Stabilizability check failed. At least one uncontrollable mode is unstable.');
end

Q1 = Q_base;
R1 = 5*R_base;
G_lqr8_1 = lqr(A8_open, B8, Q1, R1);
A8_cl_1 = A8_open - B8*G_lqr8_1;
lambda8_cl_1 = eig(A8_cl_1);
ModeLQR8_1 = classify_8state_modes(lambda8_cl_1, par.omega_v, f_n_qc);

fprintf('\nController 1: conservative 8-state LQR\n');
fprintf('G8_1 = ['); fprintf(' %.6e', G_lqr8_1); fprintf(' ]\n');
fprintf('max real(lambda) = %.6e rad/s\n', max(real(lambda8_cl_1)));

Q2 = Q_base;
Q2(3,3) = 20*Q2(3,3);
Q2(4,4) = 10*Q2(4,4);
Q2(7,7) = 10*Q2(7,7);
Q2(8,8) = 5*Q2(8,8);

R2 = 0.5*R_base;
G_lqr8_2 = lqr(A8_open, B8, Q2, R2);
A8_cl_2 = A8_open - B8*G_lqr8_2;
lambda8_cl_2 = eig(A8_cl_2);
ModeLQR8_2 = classify_8state_modes(lambda8_cl_2, par.omega_v, f_n_qc);

fprintf('\nController 2: aggressive 8-state LQR\n');
fprintf('G8_2 = ['); fprintf(' %.6e', G_lqr8_2); fprintf(' ]\n');
fprintf('max real(lambda) = %.6e rad/s\n', max(real(lambda8_cl_2)));

C_xp8 = [0 0 1 0 0 0 0 0];
f_ref_Hz = 0.5;
omega_ref = 2*pi*f_ref_Hz;
I8 = eye(n_states);

C_xp8_s = C_xp8*Sx;
A8_cl_1_s = Sx \ A8_cl_1 * Sx;
A8_cl_2_s = Sx \ A8_cl_2 * Sx;

H_low_1 = C_xp8_s*((1i*omega_ref*I8 - A8_cl_1_s)\B8_s);
H_low_2 = C_xp8_s*((1i*omega_ref*I8 - A8_cl_2_s)\B8_s);

Gref_1 = 1/abs(H_low_1);
Gref_2 = 1/abs(H_low_2);

phase_low_1_deg = angle(H_low_1)*180/pi;
phase_low_2_deg = angle(H_low_2)*180/pi;

Gref_dc_1 = NaN;
Gref_dc_2 = NaN;
H_dc_1 = NaN;
H_dc_2 = NaN;

fprintf('\n8-state reference gains\n');
fprintf('Reference frequency f_ref = %.3f Hz\n', f_ref_Hz);
fprintf('Controller 1 |H_0p5Hz| = %.6e m/V, Gref = %.6e V/m\n', abs(H_low_1), Gref_1);
fprintf('Controller 2 |H_0p5Hz| = %.6e m/V, Gref = %.6e V/m\n', abs(H_low_2), Gref_2);

%% 12. Task 2 summary tables

OpenLoopSummaryTable = compact_modal_summary("Open-loop", lambda8_open, par.omega_v, f_n_qc);

ClosedLoopSummaryTable = table();
ClosedLoopSummaryTable = [ClosedLoopSummaryTable; compact_modal_summary("Selected 8-state PD", lambda8_PD, par.omega_v, f_n_qc)];
ClosedLoopSummaryTable = [ClosedLoopSummaryTable; compact_modal_summary("8-state LQR conservative", lambda8_cl_1, par.omega_v, f_n_qc)];
ClosedLoopSummaryTable = [ClosedLoopSummaryTable; compact_modal_summary("8-state LQR aggressive", lambda8_cl_2, par.omega_v, f_n_qc)];

disp(' ');
disp('Task 2 open-loop compact modal summary');
disp(OpenLoopSummaryTable);

disp(' ');
disp('Task 2 closed-loop compact modal summary');
disp(ClosedLoopSummaryTable);

ControllerName = {'8-state LQR conservative'; '8-state LQR aggressive'};

LQR8GainTable = table( ...
    ControllerName(:), ...
    [G_lqr8_1(1); G_lqr8_2(1)], ...
    [G_lqr8_1(2); G_lqr8_2(2)], ...
    [G_lqr8_1(3); G_lqr8_2(3)], ...
    [G_lqr8_1(4); G_lqr8_2(4)], ...
    [G_lqr8_1(5); G_lqr8_2(5)], ...
    [G_lqr8_1(6); G_lqr8_2(6)], ...
    [G_lqr8_1(7); G_lqr8_2(7)], ...
    [G_lqr8_1(8); G_lqr8_2(8)], ...
    [Gref_dc_1; Gref_dc_2], ...
    [Gref_1; Gref_2], ...
    [all(real(lambda8_cl_1) < 0); all(real(lambda8_cl_2) < 0)], ...
    [max(real(lambda8_cl_1)); max(real(lambda8_cl_2))], ...
    'VariableNames', { ...
        'Controller', ...
        'Gp1_V_per_Pa', ...
        'Gp2_V_per_Pa', ...
        'Gxp_V_per_m', ...
        'Gvp_V_per_m_s', ...
        'Gxv_V_per_m', ...
        'Gvv_V_per_m_s', ...
        'Gxa_V_per_m', ...
        'Gva_V_per_m_s', ...
        'Gref_DC_V_per_m', ...
        'Gref_0p5Hz_V_per_m', ...
        'Stable', ...
        'Max_real_lambda_rad_s'});

disp(' ');
disp('8-state LQR gain table');
disp(LQR8GainTable);

ControllerLabel = { ...
    'Open-loop'; ...
    'Selected 8-state PD'; ...
    '8-state LQR conservative'; ...
    '8-state LQR aggressive'};

LambdaCell = {lambda8_open; lambda8_PD; lambda8_cl_1; lambda8_cl_2};
Part4FullEigenTable = build_full_eigen_table(ControllerLabel, LambdaCell);

disp(' ');
disp('Task 2 full eigenvalue table');
disp(Part4FullEigenTable);


%% 13. Task 2 plot - open-loop eigenvalues

fig_open = figure('Color','w');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');

nexttile;
hold on; box on;
plot(real(lambda8_open), imag(lambda8_open), 'ko', 'MarkerSize', 7, 'LineWidth', 1.6);
xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
title('Full open-loop eigenvalue map', 'Interpreter','tex');

nexttile;
hold on; box on;
idx_zoom_open = abs(imag(lambda8_open)) < 0.75*par.omega_v;
lambda_zoom_open = lambda8_open(idx_zoom_open);
plot(real(lambda_zoom_open), imag(lambda_zoom_open), 'ko', 'MarkerSize', 7, 'LineWidth', 1.6);
xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
xlim([-5 0.5]);
ylim([-5 5]);
xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
title('Zoom on actuator/payload modes', 'Interpreter','tex');

file_eig_open = fullfile(figure_path, 'fig_4_02_task2_open_loop_8state_eigenvalues.pdf');
disable_interactivity(fig_open);
exportgraphics(fig_open, file_eig_open, 'ContentType','vector');

fprintf('\nOpen-loop eigenvalue figure saved\n%s\n', file_eig_open);

%% 14. Task 2 plot - closed-loop 8-state PD and LQR eigenvalues

fig_closed = figure('Color','w');
tl = tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
colors_cl = lines(3);

lambda_zoom_PD = lambda8_PD(abs(imag(lambda8_PD)) < 0.75*par.omega_v);
lambda_zoom_1  = lambda8_cl_1(abs(imag(lambda8_cl_1)) < 0.75*par.omega_v);
lambda_zoom_2  = lambda8_cl_2(abs(imag(lambda8_cl_2)) < 0.75*par.omega_v);

ax_full = nexttile([2 1]);
hold(ax_full,'on'); box(ax_full,'on');
plot(ax_full, real(lambda8_open), imag(lambda8_open), 'ko', 'MarkerSize', 7, 'LineWidth', 1.4, 'DisplayName','Open-loop');
plot(ax_full, real(lambda8_PD), imag(lambda8_PD), 's', 'Color', colors_cl(1,:), 'MarkerSize', 8, 'LineWidth', 1.8, 'DisplayName','Selected 8-state PD');
plot(ax_full, real(lambda8_cl_1), imag(lambda8_cl_1), 'x', 'Color', colors_cl(2,:), 'MarkerSize', 8, 'LineWidth', 1.8, 'DisplayName','8-state LQR conservative');
plot(ax_full, real(lambda8_cl_2), imag(lambda8_cl_2), '+', 'Color', colors_cl(3,:), 'MarkerSize', 8, 'LineWidth', 1.8, 'DisplayName','8-state LQR aggressive');
xline(ax_full, 0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(ax_full, 0,'b--','LineWidth',1.0,'HandleVisibility','off');
xlabel(ax_full, 'Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel(ax_full, 'Imag(\lambda) [rad/s]', 'Interpreter','tex');
title(ax_full, 'Full closed-loop eigenvalue map', 'Interpreter','tex');

ax_zoom1 = nexttile;
hold(ax_zoom1,'on'); box(ax_zoom1,'on');
plot(ax_zoom1, real(lambda_zoom_open), imag(lambda_zoom_open), 'ko', 'MarkerSize', 7, 'LineWidth', 1.4);
plot(ax_zoom1, real(lambda_zoom_PD), imag(lambda_zoom_PD), 's', 'Color', colors_cl(1,:), 'MarkerSize', 8, 'LineWidth', 1.8);
plot(ax_zoom1, real(lambda_zoom_1), imag(lambda_zoom_1), 'x', 'Color', colors_cl(2,:), 'MarkerSize', 8, 'LineWidth', 1.8);
plot(ax_zoom1, real(lambda_zoom_2), imag(lambda_zoom_2), '+', 'Color', colors_cl(3,:), 'MarkerSize', 8, 'LineWidth', 1.8);
xline(ax_zoom1, 0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(ax_zoom1, 0,'b--','LineWidth',1.0,'HandleVisibility','off');
xlim(ax_zoom1, [-20 0.5]);
ylim(ax_zoom1, [-10 10]);
xlabel(ax_zoom1, 'Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel(ax_zoom1, 'Imag(\lambda) [rad/s]', 'Interpreter','tex');
title(ax_zoom1, 'Zoom 1: actuator/payload modes', 'Interpreter','tex');

ax_zoom2 = nexttile;
hold(ax_zoom2,'on'); box(ax_zoom2,'on');
plot(ax_zoom2, real(lambda_zoom_open), imag(lambda_zoom_open), 'ko', 'MarkerSize', 7, 'LineWidth', 1.4);
plot(ax_zoom2, real(lambda_zoom_PD), imag(lambda_zoom_PD), 's', 'Color', colors_cl(1,:), 'MarkerSize', 8, 'LineWidth', 1.8);
plot(ax_zoom2, real(lambda_zoom_1), imag(lambda_zoom_1), 'x', 'Color', colors_cl(2,:), 'MarkerSize', 8, 'LineWidth', 1.8);
plot(ax_zoom2, real(lambda_zoom_2), imag(lambda_zoom_2), '+', 'Color', colors_cl(3,:), 'MarkerSize', 8, 'LineWidth', 1.8);
xline(ax_zoom2, 0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(ax_zoom2, 0,'b--','LineWidth',1.0,'HandleVisibility','off');
xlim(ax_zoom2, [-1 0.5]);
ylim(ax_zoom2, [-0.5 0.5]);
xlabel(ax_zoom2, 'Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel(ax_zoom2, 'Imag(\lambda) [rad/s]', 'Interpreter','tex');
title(ax_zoom2, 'Zoom 2: low-frequency modes', 'Interpreter','tex');

lgd = legend(ax_full, 'Orientation','horizontal', 'NumColumns',4, 'Interpreter','tex');
lgd.Layout.Tile = 'south';
lgd.Box = 'on';
lgd.FontName = 'Courier New';

file_eig_closed = fullfile(figure_path, 'fig_4_03_task2_closed_loop_8state_PD_LQR_eigenvalues.pdf');
disable_interactivity(fig_closed);
exportgraphics(fig_closed, file_eig_closed, 'ContentType','vector');

fprintf('\nClosed-loop 8-state PD/LQR eigenvalue figure saved\n%s\n', file_eig_closed);

%% 15. Save Part IV Tasks 1-2 data and tables

writetable(QuarterCarParameterTable, fullfile(data_part4_path, 'part4_task1_quarter_car_parameter_table.csv'));
writetable(QuarterCarModeTable, fullfile(data_part4_path, 'part4_task1_quarter_car_mode_table.csv'));
writetable(QuarterCarDampedEigenTable, fullfile(data_part4_path, 'part4_task1_quarter_car_damped_eigen_table.csv'));
writetable(OperatingPointLoadedTable, fullfile(data_part4_path, 'part4_task2_loaded_operating_point_table.csv'));
writetable(OpenLoopEigenTable8, fullfile(data_part4_path, 'part4_task2_open_loop_eigen_table.csv'));
writetable(PD8GainSweepTable, fullfile(data_part4_path, 'part4_task2_PD_gain_sweep_table.csv'));
writetable(PD8SelectedTable, fullfile(data_part4_path, 'part4_task2_selected_PD_table.csv'));
writetable(LQR8GainTable, fullfile(data_part4_path, 'part4_task2_LQR_gain_table.csv'));
writetable(Part4FullEigenTable, fullfile(data_part4_path, 'part4_task2_full_eigen_table.csv'));
writetable(OpenLoopSummaryTable, fullfile(data_part4_path, 'part4_task2_open_loop_modal_summary.csv'));
writetable(ClosedLoopSummaryTable, fullfile(data_part4_path, 'part4_task2_closed_loop_modal_summary.csv'));

part4_tasks1_2_data = struct();
part4_tasks1_2_data.description = ...
    'Part IV Tasks 1-2 - Quarter-car dynamics, 8-state coupling, 8-state PD, and 8-state LQR design';
part4_tasks1_2_data.source_files.part2b_task4A = part2b_task4A_file;
part4_tasks1_2_data.selected_system.ps_bar   = ps_bar;
part4_tasks1_2_data.selected_system.ps_Pa    = ps_Pa;
part4_tasks1_2_data.selected_system.cylinder = cyl_name;
part4_tasks1_2_data.selected_system.valve    = valve_name;
part4_tasks1_2_data.selected_system.stroke_m = L_selected;
part4_tasks1_2_data.selected_system.A1  = A1;
part4_tasks1_2_data.selected_system.A2  = A2;
part4_tasks1_2_data.selected_system.V10 = V10;
part4_tasks1_2_data.selected_system.V20 = V20;
part4_tasks1_2_data.selected_system.P10_original = P10_original;
part4_tasks1_2_data.selected_system.P20_original = P20_original;
part4_tasks1_2_data.task1.quarter_car.parameters = qc;
part4_tasks1_2_data.task1.quarter_car.ParameterTable = QuarterCarParameterTable;
part4_tasks1_2_data.task1.quarter_car.M = M_qc;
part4_tasks1_2_data.task1.quarter_car.C = C_qc;
part4_tasks1_2_data.task1.quarter_car.K = K_qc;
part4_tasks1_2_data.task1.quarter_car.undamped.omega_n_rad_s = omega_n_qc;
part4_tasks1_2_data.task1.quarter_car.undamped.f_n_Hz = f_n_qc;
part4_tasks1_2_data.task1.quarter_car.undamped.Phi = Phi_undamped;
part4_tasks1_2_data.task1.quarter_car.undamped.ModeTable = QuarterCarModeTable;
part4_tasks1_2_data.task1.quarter_car.damped.A_qc = A_qc_damped;
part4_tasks1_2_data.task1.quarter_car.damped.lambda = lambda_qc_damped;
part4_tasks1_2_data.task1.quarter_car.damped.EigenTable = QuarterCarDampedEigenTable;
part4_tasks1_2_data.task2.coupling.state_vector = "[Dp1; Dp2; Dxp; Dvp; Dxv; Dvv; Dxa; Dva]";
part4_tasks1_2_data.task2.coupling.mp_kg = mp;
part4_tasks1_2_data.task2.coupling.ma_kg = ma;
part4_tasks1_2_data.task2.coupling.m_static_kg = m_static;
part4_tasks1_2_data.task2.coupling.m_total_represented_kg = m_total_represented;
part4_tasks1_2_data.task2.coupling.ka_N_m = ka;
part4_tasks1_2_data.task2.coupling.da_N_s_m = da;
part4_tasks1_2_data.task2.operating_point.P10_loaded = P10_loaded;
part4_tasks1_2_data.task2.operating_point.P20_loaded = P20_loaded;
part4_tasks1_2_data.task2.operating_point.dp1_ref_loaded = dp1_ref_loaded;
part4_tasks1_2_data.task2.operating_point.dp2_ref_loaded = dp2_ref_loaded;
part4_tasks1_2_data.task2.operating_point.Kq1_loaded = Kq1_loaded;
part4_tasks1_2_data.task2.operating_point.Kq2_loaded = Kq2_loaded;
part4_tasks1_2_data.task2.operating_point.Kc1_loaded = Kc1_loaded;
part4_tasks1_2_data.task2.operating_point.Kc2_loaded = Kc2_loaded;
part4_tasks1_2_data.task2.operating_point.Table = OperatingPointLoadedTable;
part4_tasks1_2_data.task2.A8_open = A8_open;
part4_tasks1_2_data.task2.B8 = B8;
part4_tasks1_2_data.task2.open_loop.lambda8 = lambda8_open;
part4_tasks1_2_data.task2.open_loop.EigenTable = OpenLoopEigenTable8;
part4_tasks1_2_data.task2.open_loop.ModeInterpretation = OpenLoopModeInterpretation;
part4_tasks1_2_data.task2.open_loop.SummaryTable = OpenLoopSummaryTable;
part4_tasks1_2_data.task2.PD.voltage_fraction = voltage_fraction_PD;
part4_tasks1_2_data.task2.PD.Dxp_ref_gain = Dxp_ref_gain_PD;
part4_tasks1_2_data.task2.PD.Dvp_ref_gain = Dvp_ref_gain_PD;
part4_tasks1_2_data.task2.PD.GP_scale = GP_scale_PD;
part4_tasks1_2_data.task2.PD.GD_scale = GD_scale_PD;
part4_tasks1_2_data.task2.PD.gain_index = gain_index_PD;
part4_tasks1_2_data.task2.PD.Sweep = SweepPD8;
part4_tasks1_2_data.task2.PD.GainSweepTable = PD8GainSweepTable;
part4_tasks1_2_data.task2.PD.SelectedTable = PD8SelectedTable;
part4_tasks1_2_data.task2.PD.G = G_PD8;
part4_tasks1_2_data.task2.PD.GP = GP_PD8;
part4_tasks1_2_data.task2.PD.GD = GD_PD8;
part4_tasks1_2_data.task2.PD.A_cl = A8_PD;
part4_tasks1_2_data.task2.PD.lambda = lambda8_PD;
part4_tasks1_2_data.task2.PD.Mode = ModePD8;
part4_tasks1_2_data.task2.PD.ModeInterpretation = ModePD8Interpretation;
part4_tasks1_2_data.task2.LQR.scales.p_ref = p_ref;
part4_tasks1_2_data.task2.LQR.scales.xp_ref = xp_ref;
part4_tasks1_2_data.task2.LQR.scales.vp_ref = vp_ref;
part4_tasks1_2_data.task2.LQR.scales.xv_ref = xv_ref;
part4_tasks1_2_data.task2.LQR.scales.vv_ref = vv_ref;
part4_tasks1_2_data.task2.LQR.scales.xa_ref = xa_ref;
part4_tasks1_2_data.task2.LQR.scales.va_ref = va_ref;
part4_tasks1_2_data.task2.LQR.scales.u_ref_scale = u_ref_scale;
part4_tasks1_2_data.task2.LQR.Q_base = Q_base;
part4_tasks1_2_data.task2.LQR.R_base = R_base;
part4_tasks1_2_data.task2.controllability.rank = rank_Co;
part4_tasks1_2_data.task2.controllability.PBH_mode_controllable = ModeControllable;
part4_tasks1_2_data.task2.controllability.uncontrollable_lambda = UncontrollableLambda;
part4_tasks1_2_data.task2.controllability.uncontrollable_stable = UncontrollableStable;
part4_tasks1_2_data.task2.controllability.stabilizable = SystemStabilizable;
part4_tasks1_2_data.task2.Controller1.name = '8-state LQR conservative';
part4_tasks1_2_data.task2.Controller1.Q = Q1;
part4_tasks1_2_data.task2.Controller1.R = R1;
part4_tasks1_2_data.task2.Controller1.G = G_lqr8_1;
part4_tasks1_2_data.task2.Controller1.A_cl = A8_cl_1;
part4_tasks1_2_data.task2.Controller1.lambda = lambda8_cl_1;
part4_tasks1_2_data.task2.Controller1.Mode = ModeLQR8_1;
part4_tasks1_2_data.task2.Controller1.Gref_dc = Gref_dc_1;
part4_tasks1_2_data.task2.Controller1.Gref = Gref_1;
part4_tasks1_2_data.task2.Controller1.H_dc = H_dc_1;
part4_tasks1_2_data.task2.Controller1.H_low = H_low_1;
part4_tasks1_2_data.task2.Controller1.phase_low_deg = phase_low_1_deg;
part4_tasks1_2_data.task2.Controller2.name = '8-state LQR aggressive';
part4_tasks1_2_data.task2.Controller2.Q = Q2;
part4_tasks1_2_data.task2.Controller2.R = R2;
part4_tasks1_2_data.task2.Controller2.G = G_lqr8_2;
part4_tasks1_2_data.task2.Controller2.A_cl = A8_cl_2;
part4_tasks1_2_data.task2.Controller2.lambda = lambda8_cl_2;
part4_tasks1_2_data.task2.Controller2.Mode = ModeLQR8_2;
part4_tasks1_2_data.task2.Controller2.Gref_dc = Gref_dc_2;
part4_tasks1_2_data.task2.Controller2.Gref = Gref_2;
part4_tasks1_2_data.task2.Controller2.H_dc = H_dc_2;
part4_tasks1_2_data.task2.Controller2.H_low = H_low_2;
part4_tasks1_2_data.task2.Controller2.phase_low_deg = phase_low_2_deg;
part4_tasks1_2_data.task2.LQR.GainTable = LQR8GainTable;
part4_tasks1_2_data.task2.closed_loop.SummaryTable = ClosedLoopSummaryTable;
part4_tasks1_2_data.task2.eigenvalues.FullEigenTable = Part4FullEigenTable;
part4_tasks1_2_data.task2.reference.f_ref_Hz = f_ref_Hz;
part4_tasks1_2_data.task2.reference.omega_ref = omega_ref;
part4_tasks1_2_data.figures.quarter_car_mode_shapes = file_modes;
part4_tasks1_2_data.figures.open_loop_eigenvalues = file_eig_open;
part4_tasks1_2_data.figures.closed_loop_PD_LQR_eigenvalues = file_eig_closed;
part4_tasks1_2_data.figures.all = {file_modes; file_eig_open; file_eig_closed};

task_file = fullfile(data_part4_path, 'part4_tasks1_2_quarter_car_8state_PD_LQR_coupling.mat');
save(task_file, 'part4_tasks1_2_data');

fprintf('\nPart IV Tasks 1-2 data saved\n%s\n', task_file);

%% 16. Task 3A servo valve alone

fprintf('\nTask 3A servo valve alone\n');

u_min = -10;
u_max =  10;
u_vec = linspace(u_min, u_max, 1001).';

xv_vec = par.k_v * u_vec;
xv_max_pos = par.k_v * u_max;
xv_max_neg = par.k_v * u_min;
xv_max_abs = max(abs([xv_max_pos xv_max_neg]));

dp_unloaded = ps_Pa/2;
q_unloaded_vec = par.Cq * par.w .* xv_vec .* sqrt((2/par.rho) * dp_unloaded);
q_unloaded_abs_vec = abs(q_unloaded_vec);
q_unloaded_max = par.Cq * par.w * xv_max_abs * sqrt((2/par.rho) * dp_unloaded);
q_unloaded_max_Lmin = q_unloaded_max * 60 * 1e3;

fprintf('\nServo-valve input and unloaded flow\n');
fprintf('Input voltage range = [%.1f, %.1f] V\n', u_min, u_max);
fprintf('Static gain k_v = %.6e m/V\n', par.k_v);
fprintf('maximum stroke abs = %.6e m = %.6f mm\n', xv_max_abs, xv_max_abs*1e3);
fprintf('q_unloaded,max = %.6e m^3/s = %.6f L/min\n', q_unloaded_max, q_unloaded_max_Lmin);

ServoValveAloneTable = table( ...
    valve_name, ...
    ps_bar, ...
    par.k_v, ...
    u_min, ...
    u_max, ...
    xv_max_abs, ...
    xv_max_abs*1e3, ...
    dp_unloaded/1e5, ...
    q_unloaded_max, ...
    q_unloaded_max_Lmin, ...
    'VariableNames', { ...
        'Valve', ...
        'SupplyPressure_bar', ...
        'k_v_m_per_V', ...
        'u_min_V', ...
        'u_max_V', ...
        'xv_max_m', ...
        'xv_max_mm', ...
        'Delta_p_unloaded_bar', ...
        'q_unloaded_max_m3_s', ...
        'q_unloaded_max_L_min'});

disp(' ');
disp('Task 3A servo valve alone table');
disp(ServoValveAloneTable);

fig_task3A = figure('Color','w');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');

nexttile;
hold on; box on;
plot(u_vec, xv_vec*1e3, 'r-', 'LineWidth', 1.6);
xline(0,'k--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'k--','LineWidth',1.0,'HandleVisibility','off');
xlabel('Input voltage u [V]', 'Interpreter','tex');
ylabel('Spool displacement x_v [mm]', 'Interpreter','tex');
title('Servo-valve static spool displacement', 'Interpreter','tex');

nexttile;
hold on; box on;
plot(u_vec, q_unloaded_vec*60*1e3, 'b-', 'LineWidth', 1.6);
xline(0,'k--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'k--','LineWidth',1.0,'HandleVisibility','off');
xlabel('Input voltage u [V]', 'Interpreter','tex');
ylabel('Unloaded flow rate q [L/min]', 'Interpreter','tex');
title('Unloaded servo-valve flow rate', 'Interpreter','tex');

file_task3A = fullfile(figure_path, 'fig_4_04_task3A_servo_valve_alone.pdf');
disable_interactivity(fig_task3A);
exportgraphics(fig_task3A, file_task3A, 'ContentType','vector');

part4_task3A_data = struct();
part4_task3A_data.description = ...
    'Part IV Task 3A - Servo valve alone: maximum spool stroke and unloaded flow rate';
part4_task3A_data.selected_system.ps_bar = ps_bar;
part4_task3A_data.selected_system.ps_Pa = ps_Pa;
part4_task3A_data.selected_system.valve = valve_name;
part4_task3A_data.input.u_min = u_min;
part4_task3A_data.input.u_max = u_max;
part4_task3A_data.input.u_vec = u_vec;
part4_task3A_data.spool.k_v = par.k_v;
part4_task3A_data.spool.xv_vec = xv_vec;
part4_task3A_data.spool.xv_max_pos = xv_max_pos;
part4_task3A_data.spool.xv_max_neg = xv_max_neg;
part4_task3A_data.spool.xv_max_abs = xv_max_abs;
part4_task3A_data.flow.assumption = ...
    'Unloaded four-way valve with zero load pressure and Delta_p = p_s/2 per active metering edge';
part4_task3A_data.flow.dp_unloaded = dp_unloaded;
part4_task3A_data.flow.q_unloaded_vec = q_unloaded_vec;
part4_task3A_data.flow.q_unloaded_abs_vec = q_unloaded_abs_vec;
part4_task3A_data.flow.q_unloaded_max = q_unloaded_max;
part4_task3A_data.flow.q_unloaded_max_Lmin = q_unloaded_max_Lmin;
part4_task3A_data.Table = ServoValveAloneTable;
part4_task3A_data.figure = file_task3A;

task3A_file = fullfile(data_part4_path, 'part4_task3A_servo_valve_alone.mat');
save(task3A_file, 'part4_task3A_data');
writetable(ServoValveAloneTable, fullfile(data_part4_path, 'part4_task3A_servo_valve_alone_table.csv'));

fprintf('\nTask 3A data saved\n%s\n', task3A_file);

%% 17. Task 3B servo valve with unloaded hydraulic piston

fprintf('\nTask 3B servo valve with unloaded hydraulic piston\n');

part3_task2_file = fullfile(data_part3_path, 'part3_task2_full_state_feedback_LQR.mat');

if ~isfile(part3_task2_file)
    error('Part III Task 2 file not found:\n%s', part3_task2_file);
end

load(part3_task2_file, 'part3_task2_data');

G_LQR1_6 = part3_task2_data.Controller1.G;
G_LQR2_6 = part3_task2_data.Controller2.G;

fprintf('\nControllers loaded from Part III for the unloaded 6-state comparison\n');
fprintf('LQR conservative G6 = ['); fprintf(' %.4e', G_LQR1_6); fprintf(' ]\n');
fprintf('LQR aggressive   G6 = ['); fprintf(' %.4e', G_LQR2_6); fprintf(' ]\n');

u_amp = 1.0;
f_input_Hz = 1.0;
omega_input = 2*pi*f_input_Hz;
n_periods = 12;
t_final = n_periods/f_input_Hz;
tspan_task3B = [0 t_final];
X0_6 = zeros(6,1);
u_cmd_fun = @(t) u_amp*sin(omega_input*t);
opts_task3B = odeset('RelTol',1e-8,'AbsTol',1e-10,'MaxStep',1e-3);
C_xp6 = [0 0 1 0 0 0];

ode_open_6 = @(t,X) A6*X + B6*u_cmd_fun(t);
[t_open, X_open] = ode15s(ode_open_6, tspan_task3B, X0_6, opts_task3B);

u_open = u_amp*sin(omega_input*t_open);
p1_open = P10_original + X_open(:,1);
p2_open = P20_original + X_open(:,2);
xp_open = X_open(:,3);

T_input = 1/f_input_Hz;
t_ss_start = t_final - 2*T_input;
idx_open_ss = t_open >= t_ss_start;

xp_open_amp_ss = 0.5*(max(xp_open(idx_open_ss)) - min(xp_open(idx_open_ss)));
u_open_amp_ss = 0.5*(max(u_open(idx_open_ss)) - min(u_open(idx_open_ss)));
gain_xp_per_V_open = xp_open_amp_ss/u_open_amp_ss;

r_amp = xp_open_amp_ss;
r_fun = @(t) r_amp*sin(omega_input*t);

I6 = eye(6);
A_cl_LQR1_6 = A6 - B6*G_LQR1_6;
A_cl_LQR2_6 = A6 - B6*G_LQR2_6;

H_1Hz_LQR1 = C_xp6*((1i*omega_input*I6 - A_cl_LQR1_6)\B6);
H_1Hz_LQR2 = C_xp6*((1i*omega_input*I6 - A_cl_LQR2_6)\B6);

Gref_1Hz_LQR1 = 1/abs(H_1Hz_LQR1);
Gref_1Hz_LQR2 = 1/abs(H_1Hz_LQR2);

phase_1Hz_LQR1_deg = angle(H_1Hz_LQR1)*180/pi;
phase_1Hz_LQR2_deg = angle(H_1Hz_LQR2)*180/pi;

ode_LQR1_6 = @(t,X) A_cl_LQR1_6*X + B6*Gref_1Hz_LQR1*r_fun(t);
ode_LQR2_6 = @(t,X) A_cl_LQR2_6*X + B6*Gref_1Hz_LQR2*r_fun(t);

[t_lqr1, X_lqr1] = ode15s(ode_LQR1_6, tspan_task3B, X0_6, opts_task3B);
[t_lqr2, X_lqr2] = ode15s(ode_LQR2_6, tspan_task3B, X0_6, opts_task3B);

r_lqr1 = r_amp*sin(omega_input*t_lqr1);
r_lqr2 = r_amp*sin(omega_input*t_lqr2);

p1_lqr1 = P10_original + X_lqr1(:,1);
p2_lqr1 = P20_original + X_lqr1(:,2);
p1_lqr2 = P10_original + X_lqr2(:,1);
p2_lqr2 = P20_original + X_lqr2(:,2);

xp_lqr1 = X_lqr1(:,3);
xp_lqr2 = X_lqr2(:,3);

u_lqr1 = Gref_1Hz_LQR1*r_lqr1 - X_lqr1*G_LQR1_6.';
u_lqr2 = Gref_1Hz_LQR2*r_lqr2 - X_lqr2*G_LQR2_6.';

e_lqr1 = r_lqr1 - xp_lqr1;
e_lqr2 = r_lqr2 - xp_lqr2;

idx_lqr1_ss = t_lqr1 >= t_ss_start;
idx_lqr2_ss = t_lqr2 >= t_ss_start;

xp_lqr1_amp_ss = 0.5*(max(xp_lqr1(idx_lqr1_ss)) - min(xp_lqr1(idx_lqr1_ss)));
xp_lqr2_amp_ss = 0.5*(max(xp_lqr2(idx_lqr2_ss)) - min(xp_lqr2(idx_lqr2_ss)));
r_lqr1_amp_ss = 0.5*(max(r_lqr1(idx_lqr1_ss)) - min(r_lqr1(idx_lqr1_ss)));
r_lqr2_amp_ss = 0.5*(max(r_lqr2(idx_lqr2_ss)) - min(r_lqr2(idx_lqr2_ss)));

tracking_gain_lqr1 = xp_lqr1_amp_ss/r_lqr1_amp_ss;
tracking_gain_lqr2 = xp_lqr2_amp_ss/r_lqr2_amp_ss;

u_lqr1_abs_max = max(abs(u_lqr1));
u_lqr2_abs_max = max(abs(u_lqr2));

rms_error_lqr1 = sqrt(mean(e_lqr1(idx_lqr1_ss).^2));
rms_error_lqr2 = sqrt(mean(e_lqr2(idx_lqr2_ss).^2));

M_open = task3B_hydraulic_metrics(X_open, u_open, idx_open_ss, P10_original, P20_original);
M_lqr1 = task3B_hydraulic_metrics(X_lqr1, u_lqr1, idx_lqr1_ss, P10_original, P20_original);
M_lqr2 = task3B_hydraulic_metrics(X_lqr2, u_lqr2, idx_lqr2_ss, P10_original, P20_original);

Task3BHydraulicMetricsTable = table( ...
    ["Open-loop"; "LQR conservative"; "LQR aggressive"], ...
    [M_open.dp1_amp_ss_bar; M_lqr1.dp1_amp_ss_bar; M_lqr2.dp1_amp_ss_bar], ...
    [M_open.dp2_amp_ss_bar; M_lqr1.dp2_amp_ss_bar; M_lqr2.dp2_amp_ss_bar], ...
    [M_open.max_abs_dp1_bar; M_lqr1.max_abs_dp1_bar; M_lqr2.max_abs_dp1_bar], ...
    [M_open.max_abs_dp2_bar; M_lqr1.max_abs_dp2_bar; M_lqr2.max_abs_dp2_bar], ...
    [M_open.p1_min_bar; M_lqr1.p1_min_bar; M_lqr2.p1_min_bar], ...
    [M_open.p1_max_bar; M_lqr1.p1_max_bar; M_lqr2.p1_max_bar], ...
    [M_open.p2_min_bar; M_lqr1.p2_min_bar; M_lqr2.p2_min_bar], ...
    [M_open.p2_max_bar; M_lqr1.p2_max_bar; M_lqr2.p2_max_bar], ...
    [M_open.xp_amp_ss_mm; M_lqr1.xp_amp_ss_mm; M_lqr2.xp_amp_ss_mm], ...
    [M_open.max_abs_xp_mm; M_lqr1.max_abs_xp_mm; M_lqr2.max_abs_xp_mm], ...
    [M_open.max_abs_vp_mm_s; M_lqr1.max_abs_vp_mm_s; M_lqr2.max_abs_vp_mm_s], ...
    [M_open.max_abs_xv_mm; M_lqr1.max_abs_xv_mm; M_lqr2.max_abs_xv_mm], ...
    [M_open.max_abs_vv_mm_s; M_lqr1.max_abs_vv_mm_s; M_lqr2.max_abs_vv_mm_s], ...
    [M_open.max_abs_u_V; M_lqr1.max_abs_u_V; M_lqr2.max_abs_u_V], ...
    [M_open.voltage_within_limit; M_lqr1.voltage_within_limit; M_lqr2.voltage_within_limit], ...
    'VariableNames', { ...
        'Case', ...
        'Dp1_amp_ss_bar', ...
        'Dp2_amp_ss_bar', ...
        'Max_abs_Dp1_bar', ...
        'Max_abs_Dp2_bar', ...
        'p1_min_bar', ...
        'p1_max_bar', ...
        'p2_min_bar', ...
        'p2_max_bar', ...
        'xp_amp_ss_mm', ...
        'Max_abs_xp_mm', ...
        'Max_abs_vp_mm_s', ...
        'Max_abs_xv_mm', ...
        'Max_abs_vv_mm_s', ...
        'Max_abs_u_V', ...
        'Voltage_within_limit'});

if rms_error_lqr2 <= rms_error_lqr1
    best_controller_name = "LQR aggressive";
    t_best = t_lqr2; X_best = X_lqr2; xp_best = xp_lqr2; r_best = r_lqr2;
    e_best = e_lqr2; u_best = u_lqr2; p1_best = p1_lqr2; p2_best = p2_lqr2;
    G_best = G_LQR2_6; Gref_best = Gref_1Hz_LQR2;
    rms_error_best = rms_error_lqr2; xp_best_amp_ss = xp_lqr2_amp_ss;
    u_best_abs_max = u_lqr2_abs_max; idx_best_ss = idx_lqr2_ss;
else
    best_controller_name = "LQR conservative";
    t_best = t_lqr1; X_best = X_lqr1; xp_best = xp_lqr1; r_best = r_lqr1;
    e_best = e_lqr1; u_best = u_lqr1; p1_best = p1_lqr1; p2_best = p2_lqr1;
    G_best = G_LQR1_6; Gref_best = Gref_1Hz_LQR1;
    rms_error_best = rms_error_lqr1; xp_best_amp_ss = xp_lqr1_amp_ss;
    u_best_abs_max = u_lqr1_abs_max; idx_best_ss = idx_lqr1_ss;
end

fprintf('\nSelected best controller for Task 3B = %s\n', best_controller_name);
fprintf('RMS tracking error = %.6e m = %.6f mm\n', rms_error_best, rms_error_best*1e3);
fprintf('max |u(t)| = %.6f V\n', u_best_abs_max);

Task3BOpenLoopTable = table( ...
    valve_name, cyl_name, ps_bar, u_amp, f_input_Hz, ...
    xp_open_amp_ss, xp_open_amp_ss*1e3, ...
    gain_xp_per_V_open, gain_xp_per_V_open*1e3, ...
    M_open.dp1_amp_ss_bar, M_open.dp2_amp_ss_bar, ...
    M_open.p1_min_bar, M_open.p1_max_bar, ...
    M_open.p2_min_bar, M_open.p2_max_bar, ...
    'VariableNames', { ...
        'Valve', 'Cylinder', 'SupplyPressure_bar', 'InputAmplitude_V', ...
        'InputFrequency_Hz', 'OpenLoop_xpAmplitude_m', ...
        'OpenLoop_xpAmplitude_mm', 'OpenLoop_gain_m_per_V', ...
        'OpenLoop_gain_mm_per_V', 'OpenLoop_Dp1_amp_ss_bar', ...
        'OpenLoop_Dp2_amp_ss_bar', 'OpenLoop_p1_min_bar', ...
        'OpenLoop_p1_max_bar', 'OpenLoop_p2_min_bar', ...
        'OpenLoop_p2_max_bar'});

Task3BClosedLoopTable = table( ...
    ["LQR conservative"; "LQR aggressive"], ...
    [Gref_1Hz_LQR1; Gref_1Hz_LQR2], ...
    [phase_1Hz_LQR1_deg; phase_1Hz_LQR2_deg], ...
    [xp_lqr1_amp_ss; xp_lqr2_amp_ss], ...
    [xp_lqr1_amp_ss; xp_lqr2_amp_ss]*1e3, ...
    [tracking_gain_lqr1; tracking_gain_lqr2], ...
    [rms_error_lqr1; rms_error_lqr2], ...
    [rms_error_lqr1; rms_error_lqr2]*1e3, ...
    [u_lqr1_abs_max; u_lqr2_abs_max], ...
    [u_lqr1_abs_max <= u_max; u_lqr2_abs_max <= u_max], ...
    'VariableNames', { ...
        'Controller', 'Gref_1Hz_V_per_m', 'ClosedLoopPhase_1Hz_deg', ...
        'ClosedLoop_xpAmplitude_m', 'ClosedLoop_xpAmplitude_mm', ...
        'TrackingAmplitudeRatio', 'RMS_tracking_error_m', ...
        'RMS_tracking_error_mm', 'Max_abs_control_voltage_V', ...
        'Voltage_within_limit'});

disp(' ');
disp('Task 3B open-loop table');
disp(Task3BOpenLoopTable);

disp(' ');
disp('Task 3B closed-loop table');
disp(Task3BClosedLoopTable);

disp(' ');
disp('Task 3B hydraulic metrics table');
disp(Task3BHydraulicMetricsTable);

xp_open_mean_ss = mean(xp_open(idx_open_ss));
xp_open_ac = xp_open - xp_open_mean_ss;

fig_task3B_response = figure('Color','w');
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');

ax_ol = nexttile;
hold(ax_ol,'on'); box(ax_ol,'on');
yyaxis(ax_ol,'left');
h_u = plot(ax_ol, t_open, u_open, 'k--', 'LineWidth', 1.0, 'DisplayName','u_{cmd}(t)');
ylabel(ax_ol, 'Voltage [V]', 'Interpreter','tex');
ax_ol.YAxis(1).Color = 'k'; ylim([-1.5 1.5]);
yyaxis(ax_ol,'right');
ax_ol.YAxis(2).Color = 'b';
h_xp_ol = plot(ax_ol, t_open, xp_open_ac*1e3, 'b-', 'LineWidth', 1.5, 'DisplayName','x_p - mean(x_p), open-loop');
ylabel(ax_ol, 'x_p [mm]', 'Interpreter','tex');
xlim([0 10]);
xlabel(ax_ol, 'Time [s]', 'Interpreter','tex');
title(ax_ol, 'Open-loop response: valve input and piston displacement', 'Interpreter','tex');

ax_cl = nexttile;
hold(ax_cl,'on'); box(ax_cl,'on');
h_ref = plot(ax_cl, t_best, r_best*1e3, '--', 'Color', [0 0.5 0], 'LineWidth', 1.3, 'DisplayName','reference r(t)');
h_xp_cl = plot(ax_cl, t_best, xp_best*1e3, 'r-', 'LineWidth', 1.6, 'DisplayName',sprintf('x_p(t), %s', best_controller_name));
xlabel(ax_cl, 'Time [s]', 'Interpreter','tex');
ylabel(ax_cl, 'x_p [mm]', 'Interpreter','tex');
title(ax_cl, 'Closed-loop piston displacement tracking', 'Interpreter','tex');
xlim([0 10]);

lgd = legend([h_u h_xp_ol h_ref h_xp_cl], 'Orientation','horizontal', 'NumColumns',2, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3B_response = fullfile(figure_path, 'fig_4_05_task3B_open_closed_unloaded_piston_response.pdf');
disable_interactivity(fig_task3B_response);
exportgraphics(fig_task3B_response, file_task3B_response, 'ContentType','vector');

fig_task3B_error_u = figure('Color','w');
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');

ax_err = nexttile;
hold(ax_err,'on'); box(ax_err,'on');
h_err = plot(ax_err, t_best, e_best*1e3, 'b-', 'LineWidth', 1.5, 'DisplayName','e(t)=r(t)-x_p(t)');
yline(ax_err, 0, 'k:', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_err, 'Time [s]', 'Interpreter','tex');
ylabel(ax_err, 'Tracking error [mm]', 'Interpreter','tex');
title(ax_err, sprintf('Closed-loop tracking error, RMS_{ss} = %.4f mm', rms_error_best*1e3), 'Interpreter','tex');
xlim(ax_err, [0 10]); ylim(ax_err, [-1.25 1.25]);

ax_u = nexttile;
hold(ax_u,'on'); box(ax_u,'on');
h_u_best = plot(ax_u, t_best, u_best, 'Color', [0 0.5 0], 'LineWidth', 1.5, 'DisplayName',sprintf('u(t), %s', best_controller_name));
h_ulim = yline(ax_u, u_max, 'r--', 'LineWidth', 1.0, 'DisplayName','voltage limit');
yline(ax_u, -u_max, 'r--', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_u, 'Time [s]', 'Interpreter','tex');
ylabel(ax_u, 'Control voltage u(t) [V]', 'Interpreter','tex');
title(ax_u, 'Required control voltage for best closed-loop controller', 'Interpreter','tex');
xlim(ax_u, [0 10]);

lgd = legend([h_err h_u_best h_ulim], 'Orientation','horizontal', 'NumColumns',3, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3B_error_u = fullfile(figure_path, 'fig_4_06_task3B_tracking_error_and_control_voltage.pdf');
disable_interactivity(fig_task3B_error_u);
exportgraphics(fig_task3B_error_u, file_task3B_error_u, 'ContentType','vector');

fig_task3B_pressures = figure('Color','w');
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');

ax_p_ol = nexttile;
hold(ax_p_ol,'on'); box(ax_p_ol,'on');
h_p1_open = plot(ax_p_ol, t_open, p1_open/1e5, 'b-', 'LineWidth', 1.5, 'DisplayName','p_1 open-loop');
h_p2_open = plot(ax_p_ol, t_open, p2_open/1e5, 'b--', 'LineWidth', 1.5, 'DisplayName','p_2 open-loop');
xlim(ax_p_ol, [0 10]);
xlabel(ax_p_ol, 'Time [s]', 'Interpreter','tex');
ylabel(ax_p_ol, 'Pressure [bar]', 'Interpreter','tex');
title(ax_p_ol, 'Open-loop chamber pressures', 'Interpreter','tex');

ax_p_cl = nexttile;
hold(ax_p_cl,'on'); box(ax_p_cl,'on');
h_p1_best = plot(ax_p_cl, t_best, p1_best/1e5, 'r-', 'LineWidth', 1.5, 'DisplayName','p_1 closed-loop');
h_p2_best = plot(ax_p_cl, t_best, p2_best/1e5, 'r--', 'LineWidth', 1.5, 'DisplayName','p_2 closed-loop');
xlim(ax_p_cl, [0 10]);
xlabel(ax_p_cl, 'Time [s]', 'Interpreter','tex');
ylabel(ax_p_cl, 'Pressure [bar]', 'Interpreter','tex');
title(ax_p_cl, sprintf('Closed-loop chamber pressures, %s', best_controller_name), 'Interpreter','tex');

lgd = legend([h_p1_open h_p2_open h_p1_best h_p2_best], 'Orientation','horizontal', 'NumColumns',4, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3B_pressures = fullfile(figure_path, 'fig_4_07_task3B_hydraulic_pressures.pdf');
disable_interactivity(fig_task3B_pressures);
exportgraphics(fig_task3B_pressures, file_task3B_pressures, 'ContentType','vector');

part4_task3B_data = struct();
part4_task3B_data.description = 'Part IV Task 3B - Servo valve with unloaded hydraulic piston';
part4_task3B_data.source_files.part2b_task4A = part2b_task4A_file;
part4_task3B_data.source_files.part3_task2 = part3_task2_file;
part4_task3B_data.selected_system.ps_bar = ps_bar;
part4_task3B_data.selected_system.ps_Pa = ps_Pa;
part4_task3B_data.selected_system.cylinder = cyl_name;
part4_task3B_data.selected_system.valve = valve_name;
part4_task3B_data.model.A6 = A6;
part4_task3B_data.model.B6 = B6;
part4_task3B_data.model.state_vector = "[Dp1; Dp2; Dxp; Dvp; Dxv; Dvv]";
part4_task3B_data.input.u_amp = u_amp;
part4_task3B_data.input.f_input_Hz = f_input_Hz;
part4_task3B_data.input.omega_input = omega_input;
part4_task3B_data.input.t_final = t_final;
part4_task3B_data.input.t_ss_start = t_ss_start;
part4_task3B_data.open_loop.t = t_open;
part4_task3B_data.open_loop.X = X_open;
part4_task3B_data.open_loop.u = u_open;
part4_task3B_data.open_loop.p1 = p1_open;
part4_task3B_data.open_loop.p2 = p2_open;
part4_task3B_data.open_loop.xp = xp_open;
part4_task3B_data.open_loop.xp_amp_ss = xp_open_amp_ss;
part4_task3B_data.open_loop.gain_xp_per_V = gain_xp_per_V_open;
part4_task3B_data.open_loop.metrics = M_open;
part4_task3B_data.closed_loop.Controller1.name = 'LQR conservative';
part4_task3B_data.closed_loop.Controller1.G = G_LQR1_6;
part4_task3B_data.closed_loop.Controller1.Gref_1Hz = Gref_1Hz_LQR1;
part4_task3B_data.closed_loop.Controller1.phase_1Hz_deg = phase_1Hz_LQR1_deg;
part4_task3B_data.closed_loop.Controller1.t = t_lqr1;
part4_task3B_data.closed_loop.Controller1.X = X_lqr1;
part4_task3B_data.closed_loop.Controller1.r = r_lqr1;
part4_task3B_data.closed_loop.Controller1.e = e_lqr1;
part4_task3B_data.closed_loop.Controller1.u = u_lqr1;
part4_task3B_data.closed_loop.Controller1.p1 = p1_lqr1;
part4_task3B_data.closed_loop.Controller1.p2 = p2_lqr1;
part4_task3B_data.closed_loop.Controller1.xp_amp_ss = xp_lqr1_amp_ss;
part4_task3B_data.closed_loop.Controller1.rms_error = rms_error_lqr1;
part4_task3B_data.closed_loop.Controller1.u_abs_max = u_lqr1_abs_max;
part4_task3B_data.closed_loop.Controller1.metrics = M_lqr1;
part4_task3B_data.closed_loop.Controller2.name = 'LQR aggressive';
part4_task3B_data.closed_loop.Controller2.G = G_LQR2_6;
part4_task3B_data.closed_loop.Controller2.Gref_1Hz = Gref_1Hz_LQR2;
part4_task3B_data.closed_loop.Controller2.phase_1Hz_deg = phase_1Hz_LQR2_deg;
part4_task3B_data.closed_loop.Controller2.t = t_lqr2;
part4_task3B_data.closed_loop.Controller2.X = X_lqr2;
part4_task3B_data.closed_loop.Controller2.r = r_lqr2;
part4_task3B_data.closed_loop.Controller2.e = e_lqr2;
part4_task3B_data.closed_loop.Controller2.u = u_lqr2;
part4_task3B_data.closed_loop.Controller2.p1 = p1_lqr2;
part4_task3B_data.closed_loop.Controller2.p2 = p2_lqr2;
part4_task3B_data.closed_loop.Controller2.xp_amp_ss = xp_lqr2_amp_ss;
part4_task3B_data.closed_loop.Controller2.rms_error = rms_error_lqr2;
part4_task3B_data.closed_loop.Controller2.u_abs_max = u_lqr2_abs_max;
part4_task3B_data.closed_loop.Controller2.metrics = M_lqr2;
part4_task3B_data.closed_loop.best.name = best_controller_name;
part4_task3B_data.closed_loop.best.G = G_best;
part4_task3B_data.closed_loop.best.Gref_1Hz = Gref_best;
part4_task3B_data.closed_loop.best.t = t_best;
part4_task3B_data.closed_loop.best.X = X_best;
part4_task3B_data.closed_loop.best.r = r_best;
part4_task3B_data.closed_loop.best.e = e_best;
part4_task3B_data.closed_loop.best.u = u_best;
part4_task3B_data.closed_loop.best.p1 = p1_best;
part4_task3B_data.closed_loop.best.p2 = p2_best;
part4_task3B_data.closed_loop.best.xp = xp_best;
part4_task3B_data.closed_loop.best.xp_amp_ss = xp_best_amp_ss;
part4_task3B_data.closed_loop.best.rms_error = rms_error_best;
part4_task3B_data.closed_loop.best.u_abs_max = u_best_abs_max;
part4_task3B_data.tables.OpenLoop = Task3BOpenLoopTable;
part4_task3B_data.tables.ClosedLoop = Task3BClosedLoopTable;
part4_task3B_data.tables.HydraulicMetrics = Task3BHydraulicMetricsTable;
part4_task3B_data.figures.response = file_task3B_response;
part4_task3B_data.figures.error_voltage = file_task3B_error_u;
part4_task3B_data.figures.pressures = file_task3B_pressures;

task3B_file = fullfile(data_part4_path, 'part4_task3B_unloaded_hydraulic_piston.mat');
save(task3B_file, 'part4_task3B_data');
writetable(Task3BOpenLoopTable, fullfile(data_part4_path, 'part4_task3B_open_loop_table.csv'));
writetable(Task3BClosedLoopTable, fullfile(data_part4_path, 'part4_task3B_closed_loop_table.csv'));
writetable(Task3BHydraulicMetricsTable, fullfile(data_part4_path, 'part4_task3B_hydraulic_metrics_table.csv'));

fprintf('\nTask 3B data saved\n%s\n', task3B_file);

%% 18. Task 3C servo valve with loaded hydraulic piston

fprintf('\nTask 3C servo valve with loaded hydraulic piston\n');

u_amp_3C = 1.0;
f_input_3C_Hz = 1.0;
omega_input_3C = 2*pi*f_input_3C_Hz;
n_periods_3C = 12;
t_final_3C = n_periods_3C/f_input_3C_Hz;
tspan_task3C = [0 t_final_3C];
X0_8 = zeros(8,1);
u_cmd_3C_fun = @(t) u_amp_3C*sin(omega_input_3C*t);
opts_task3C = odeset('RelTol',1e-8,'AbsTol',1e-10,'MaxStep',1e-3);
C_xp8 = [0 0 1 0 0 0 0 0];

ode_open_8 = @(t,X) A8_open*X + B8*u_cmd_3C_fun(t);
[t_open_3C, X_open_3C] = ode15s(ode_open_8, tspan_task3C, X0_8, opts_task3C);

u_open_3C = u_amp_3C*sin(omega_input_3C*t_open_3C);
p1_open_3C = P10_loaded + X_open_3C(:,1);
p2_open_3C = P20_loaded + X_open_3C(:,2);
xp_open_3C = X_open_3C(:,3);
xa_open_3C = X_open_3C(:,7);

T_input_3C = 1/f_input_3C_Hz;
t_ss_start_3C = t_final_3C - 2*T_input_3C;
idx_open_3C_ss = t_open_3C >= t_ss_start_3C;

xp_open_3C_amp_ss = 0.5*(max(xp_open_3C(idx_open_3C_ss)) - min(xp_open_3C(idx_open_3C_ss)));
xa_open_3C_amp_ss = 0.5*(max(xa_open_3C(idx_open_3C_ss)) - min(xa_open_3C(idx_open_3C_ss)));
u_open_3C_amp_ss = 0.5*(max(u_open_3C(idx_open_3C_ss)) - min(u_open_3C(idx_open_3C_ss)));
gain_xp_per_V_open_3C = xp_open_3C_amp_ss/u_open_3C_amp_ss;

fprintf('\nOpen-loop loaded response\n');
fprintf('steady-state xp amplitude = %.6e m = %.6f mm\n', xp_open_3C_amp_ss, xp_open_3C_amp_ss*1e3);
fprintf('steady-state xa amplitude = %.6e m = %.6f mm\n', xa_open_3C_amp_ss, xa_open_3C_amp_ss*1e3);

r_amp_3C = xp_open_3C_amp_ss;
r_3C_fun = @(t) r_amp_3C*sin(omega_input_3C*t);

Sx8 = diag(x_scale);
A8_cl_1_s = Sx8 \ A8_cl_1 * Sx8;
A8_cl_2_s = Sx8 \ A8_cl_2 * Sx8;
B8_s = Sx8 \ B8;
C_xp8_s = C_xp8 * Sx8;

H_1Hz_8_1 = C_xp8_s*((1i*omega_input_3C*I8 - A8_cl_1_s)\B8_s);
H_1Hz_8_2 = C_xp8_s*((1i*omega_input_3C*I8 - A8_cl_2_s)\B8_s);

Gref_1Hz_8_1 = 1/abs(H_1Hz_8_1);
Gref_1Hz_8_2 = 1/abs(H_1Hz_8_2);
phase_1Hz_8_1_deg = angle(H_1Hz_8_1)*180/pi;
phase_1Hz_8_2_deg = angle(H_1Hz_8_2)*180/pi;

ode_LQR8_1 = @(t,X) A8_cl_1*X + B8*Gref_1Hz_8_1*r_3C_fun(t);
ode_LQR8_2 = @(t,X) A8_cl_2*X + B8*Gref_1Hz_8_2*r_3C_fun(t);

[t_lqr8_1, X_lqr8_1] = ode15s(ode_LQR8_1, tspan_task3C, X0_8, opts_task3C);
[t_lqr8_2, X_lqr8_2] = ode15s(ode_LQR8_2, tspan_task3C, X0_8, opts_task3C);

r_lqr8_1 = r_amp_3C*sin(omega_input_3C*t_lqr8_1);
r_lqr8_2 = r_amp_3C*sin(omega_input_3C*t_lqr8_2);

xp_lqr8_1 = X_lqr8_1(:,3);
xp_lqr8_2 = X_lqr8_2(:,3);
xa_lqr8_1 = X_lqr8_1(:,7);
xa_lqr8_2 = X_lqr8_2(:,7);

p1_lqr8_1 = P10_loaded + X_lqr8_1(:,1);
p2_lqr8_1 = P20_loaded + X_lqr8_1(:,2);
p1_lqr8_2 = P10_loaded + X_lqr8_2(:,1);
p2_lqr8_2 = P20_loaded + X_lqr8_2(:,2);

u_lqr8_1 = Gref_1Hz_8_1*r_lqr8_1 - X_lqr8_1*G_lqr8_1.';
u_lqr8_2 = Gref_1Hz_8_2*r_lqr8_2 - X_lqr8_2*G_lqr8_2.';

e_lqr8_1 = r_lqr8_1 - xp_lqr8_1;
e_lqr8_2 = r_lqr8_2 - xp_lqr8_2;

idx_lqr8_1_ss = t_lqr8_1 >= t_ss_start_3C;
idx_lqr8_2_ss = t_lqr8_2 >= t_ss_start_3C;

xp_lqr8_1_amp_ss = 0.5*(max(xp_lqr8_1(idx_lqr8_1_ss)) - min(xp_lqr8_1(idx_lqr8_1_ss)));
xp_lqr8_2_amp_ss = 0.5*(max(xp_lqr8_2(idx_lqr8_2_ss)) - min(xp_lqr8_2(idx_lqr8_2_ss)));
xa_lqr8_1_amp_ss = 0.5*(max(xa_lqr8_1(idx_lqr8_1_ss)) - min(xa_lqr8_1(idx_lqr8_1_ss)));
xa_lqr8_2_amp_ss = 0.5*(max(xa_lqr8_2(idx_lqr8_2_ss)) - min(xa_lqr8_2(idx_lqr8_2_ss)));
r_lqr8_1_amp_ss = 0.5*(max(r_lqr8_1(idx_lqr8_1_ss)) - min(r_lqr8_1(idx_lqr8_1_ss)));
r_lqr8_2_amp_ss = 0.5*(max(r_lqr8_2(idx_lqr8_2_ss)) - min(r_lqr8_2(idx_lqr8_2_ss)));

tracking_gain_lqr8_1 = xp_lqr8_1_amp_ss/r_lqr8_1_amp_ss;
tracking_gain_lqr8_2 = xp_lqr8_2_amp_ss/r_lqr8_2_amp_ss;
rms_error_lqr8_1 = sqrt(mean(e_lqr8_1(idx_lqr8_1_ss).^2));
rms_error_lqr8_2 = sqrt(mean(e_lqr8_2(idx_lqr8_2_ss).^2));
u_lqr8_1_abs_max = max(abs(u_lqr8_1));
u_lqr8_2_abs_max = max(abs(u_lqr8_2));

if rms_error_lqr8_2 <= rms_error_lqr8_1
    best_controller_3C_name = "8-state LQR aggressive";
    t_best_3C = t_lqr8_2; X_best_3C = X_lqr8_2; r_best_3C = r_lqr8_2;
    xp_best_3C = xp_lqr8_2; xa_best_3C = xa_lqr8_2; e_best_3C = e_lqr8_2;
    u_best_3C = u_lqr8_2; p1_best_3C = p1_lqr8_2; p2_best_3C = p2_lqr8_2;
    G_best_3C = G_lqr8_2; Gref_best_3C = Gref_1Hz_8_2;
    rms_error_best_3C = rms_error_lqr8_2; xp_best_3C_amp_ss = xp_lqr8_2_amp_ss;
    u_best_3C_abs_max = u_lqr8_2_abs_max;
else
    best_controller_3C_name = "8-state LQR conservative";
    t_best_3C = t_lqr8_1; X_best_3C = X_lqr8_1; r_best_3C = r_lqr8_1;
    xp_best_3C = xp_lqr8_1; xa_best_3C = xa_lqr8_1; e_best_3C = e_lqr8_1;
    u_best_3C = u_lqr8_1; p1_best_3C = p1_lqr8_1; p2_best_3C = p2_lqr8_1;
    G_best_3C = G_lqr8_1; Gref_best_3C = Gref_1Hz_8_1;
    rms_error_best_3C = rms_error_lqr8_1; xp_best_3C_amp_ss = xp_lqr8_1_amp_ss;
    u_best_3C_abs_max = u_lqr8_1_abs_max;
end

fprintf('\nSelected best controller for Task 3C = %s\n', best_controller_3C_name);
fprintf('RMS tracking error = %.6e m = %.6f mm\n', rms_error_best_3C, rms_error_best_3C*1e3);
fprintf('max |u(t)| = %.6f V\n', u_best_3C_abs_max);

Task3COpenLoopTable = table( ...
    valve_name, cyl_name, ps_bar, u_amp_3C, f_input_3C_Hz, ...
    mp, ma, m_static, ...
    xp_open_3C_amp_ss, xp_open_3C_amp_ss*1e3, ...
    xa_open_3C_amp_ss, xa_open_3C_amp_ss*1e3, ...
    gain_xp_per_V_open_3C, gain_xp_per_V_open_3C*1e3, ...
    min(p1_open_3C)/1e5, max(p1_open_3C)/1e5, ...
    min(p2_open_3C)/1e5, max(p2_open_3C)/1e5, ...
    'VariableNames', { ...
        'Valve', 'Cylinder', 'SupplyPressure_bar', 'InputAmplitude_V', ...
        'InputFrequency_Hz', 'mp_kg', 'ma_kg', 'm_static_kg', ...
        'OpenLoop_xpAmplitude_m', 'OpenLoop_xpAmplitude_mm', ...
        'OpenLoop_xaAmplitude_m', 'OpenLoop_xaAmplitude_mm', ...
        'OpenLoop_gain_m_per_V', 'OpenLoop_gain_mm_per_V', ...
        'OpenLoop_p1_min_bar', 'OpenLoop_p1_max_bar', ...
        'OpenLoop_p2_min_bar', 'OpenLoop_p2_max_bar'});

Task3CClosedLoopTable = table( ...
    ["8-state LQR conservative"; "8-state LQR aggressive"], ...
    [Gref_1Hz_8_1; Gref_1Hz_8_2], ...
    [phase_1Hz_8_1_deg; phase_1Hz_8_2_deg], ...
    [xp_lqr8_1_amp_ss; xp_lqr8_2_amp_ss], ...
    [xp_lqr8_1_amp_ss; xp_lqr8_2_amp_ss]*1e3, ...
    [xa_lqr8_1_amp_ss; xa_lqr8_2_amp_ss], ...
    [xa_lqr8_1_amp_ss; xa_lqr8_2_amp_ss]*1e3, ...
    [tracking_gain_lqr8_1; tracking_gain_lqr8_2], ...
    [rms_error_lqr8_1; rms_error_lqr8_2], ...
    [rms_error_lqr8_1; rms_error_lqr8_2]*1e3, ...
    [u_lqr8_1_abs_max; u_lqr8_2_abs_max], ...
    [u_lqr8_1_abs_max <= u_max; u_lqr8_2_abs_max <= u_max], ...
    'VariableNames', { ...
        'Controller', 'Gref_1Hz_V_per_m', 'ClosedLoopPhase_1Hz_deg', ...
        'ClosedLoop_xpAmplitude_m', 'ClosedLoop_xpAmplitude_mm', ...
        'ClosedLoop_xaAmplitude_m', 'ClosedLoop_xaAmplitude_mm', ...
        'TrackingAmplitudeRatio', 'RMS_tracking_error_m', ...
        'RMS_tracking_error_mm', 'Max_abs_control_voltage_V', ...
        'Voltage_within_limit'});

disp(' ');
disp('Task 3C open-loop loaded table');
disp(Task3COpenLoopTable);

disp(' ');
disp('Task 3C closed-loop loaded table');
disp(Task3CClosedLoopTable);

xp_open_3C_ac = xp_open_3C - mean(xp_open_3C(idx_open_3C_ss));
xa_open_3C_ac = xa_open_3C - mean(xa_open_3C(idx_open_3C_ss));
idx_best_3C_ss = t_best_3C >= t_ss_start_3C;
xa_best_3C_ac = xa_best_3C - mean(xa_best_3C(idx_best_3C_ss));

fig_task3C_response = figure('Color','w');
tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

ax_ol_3C = nexttile;
hold(ax_ol_3C,'on'); box(ax_ol_3C,'on');
yyaxis(ax_ol_3C, 'left');
h_u_3C = plot(ax_ol_3C, t_open_3C, u_open_3C, 'k--', 'LineWidth', 1.0, 'DisplayName','u_{cmd}(t)');
ylabel(ax_ol_3C, 'Voltage [V]', 'Interpreter','tex');
ax_ol_3C.YAxis(1).Color = 'k'; ylim(ax_ol_3C, [-1.5 1.5]);
yyaxis(ax_ol_3C,'right');
h_xp_ol_3C = plot(ax_ol_3C, t_open_3C, xp_open_3C_ac*1e3, 'b-', 'LineWidth', 1.5, 'DisplayName','x_p - mean(x_p), open-loop');
ylabel(ax_ol_3C, 'x_p [mm]', 'Interpreter','tex'); ax_ol_3C.YAxis(2).Color = 'b';
xlabel(ax_ol_3C, 'Time [s]', 'Interpreter','tex');
title(ax_ol_3C, 'Open-loop loaded response: valve input and piston displacement', 'Interpreter','tex');
xlim(ax_ol_3C, [0 10]);

ax_cl_3C = nexttile;
hold(ax_cl_3C,'on'); box(ax_cl_3C,'on');
h_ref_3C = plot(ax_cl_3C, t_best_3C, r_best_3C*1e3, '--', 'Color', [0 0.5 0], 'LineWidth', 1.3, 'DisplayName','reference r(t)');
h_xp_cl_3C = plot(ax_cl_3C, t_best_3C, xp_best_3C*1e3, 'r-', 'LineWidth', 1.6, 'DisplayName',sprintf('x_p(t), %s', best_controller_3C_name));
xlabel(ax_cl_3C, 'Time [s]', 'Interpreter','tex');
ylabel(ax_cl_3C, 'x_p [mm]', 'Interpreter','tex');
title(ax_cl_3C, 'Closed-loop loaded piston tracking', 'Interpreter','tex');
xlim(ax_cl_3C, [0 10]);

ax_xa_3C = nexttile;
hold(ax_xa_3C,'on'); box(ax_xa_3C,'on');
h_xa_ol_3C = plot(ax_xa_3C, t_open_3C, xa_open_3C_ac*1e3, 'b--', 'LineWidth', 1.4, 'DisplayName','x_a(t)-mean(x_a), open-loop');
h_xa_cl_3C = plot(ax_xa_3C, t_best_3C, xa_best_3C_ac*1e3, 'r:', 'LineWidth', 1.5, 'DisplayName','x_a(t)-mean(x_a), closed-loop');
xlabel(ax_xa_3C, 'Time [s]', 'Interpreter','tex');
ylabel(ax_xa_3C, 'x_a [mm]', 'Interpreter','tex');
title(ax_xa_3C, 'Payload displacement comparison', 'Interpreter','tex');
xlim(ax_xa_3C, [0 10]);

lgd = legend([h_u_3C h_xp_ol_3C h_ref_3C h_xp_cl_3C h_xa_ol_3C h_xa_cl_3C], 'Orientation','horizontal', 'NumColumns',2, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3C_response = fullfile(figure_path, 'fig_4_08_task3C_open_closed_loaded_piston_response.pdf');
disable_interactivity(fig_task3C_response);
exportgraphics(fig_task3C_response, file_task3C_response, 'ContentType','vector');

fig_task3C_error_u = figure('Color','w');
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');

ax_err_3C = nexttile;
hold(ax_err_3C,'on'); box(ax_err_3C,'on');
h_err_3C = plot(ax_err_3C, t_best_3C, e_best_3C*1e3, 'b-', 'LineWidth', 1.5, 'DisplayName','e(t)=r(t)-x_p(t)');
yline(ax_err_3C, 0, 'k:', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_err_3C, 'Time [s]', 'Interpreter','tex');
ylabel(ax_err_3C, 'Tracking error [mm]', 'Interpreter','tex');
title(ax_err_3C, sprintf('Closed-loop tracking error, RMS_{ss} = %.4f mm', rms_error_best_3C*1e3), 'Interpreter','tex');
xlim(ax_err_3C, [0 10]);

ax_u_3C = nexttile;
hold(ax_u_3C,'on'); box(ax_u_3C,'on');
h_u_best_3C = plot(ax_u_3C, t_best_3C, u_best_3C, 'Color', [0 0.5 0], 'LineWidth', 1.5, 'DisplayName',sprintf('u(t), %s', best_controller_3C_name));
h_ulim_3C = yline(ax_u_3C, u_max, 'r--', 'LineWidth', 1.0, 'DisplayName','voltage limit');
yline(ax_u_3C, -u_max, 'r--', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_u_3C, 'Time [s]', 'Interpreter','tex');
ylabel(ax_u_3C, 'Control voltage u(t) [V]', 'Interpreter','tex');
title(ax_u_3C, 'Required control voltage for best closed-loop controller', 'Interpreter','tex');
xlim(ax_u_3C, [0 10]);

lgd = legend([h_err_3C h_u_best_3C h_ulim_3C], 'Orientation','horizontal', 'NumColumns',3, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3C_error_u = fullfile(figure_path, 'fig_4_09_task3C_tracking_error_and_control_voltage.pdf');
disable_interactivity(fig_task3C_error_u);
exportgraphics(fig_task3C_error_u, file_task3C_error_u, 'ContentType','vector');

fig_task3C_pressures = figure('Color','w');
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');

ax_p_ol_3C = nexttile;
hold(ax_p_ol_3C,'on'); box(ax_p_ol_3C,'on');
h_p1_ol_3C = plot(ax_p_ol_3C, t_open_3C, p1_open_3C/1e5, 'b-', 'LineWidth', 1.5, 'DisplayName','p_1 open-loop');
h_p2_ol_3C = plot(ax_p_ol_3C, t_open_3C, p2_open_3C/1e5, 'b--', 'LineWidth', 1.5, 'DisplayName','p_2 open-loop');
xlabel(ax_p_ol_3C, 'Time [s]', 'Interpreter','tex');
ylabel(ax_p_ol_3C, 'Pressure [bar]', 'Interpreter','tex');
title(ax_p_ol_3C, 'Open-loop loaded chamber pressures', 'Interpreter','tex');
xlim(ax_p_ol_3C, [0 10]);

ax_p_cl_3C = nexttile;
hold(ax_p_cl_3C,'on'); box(ax_p_cl_3C,'on');
h_p1_cl_3C = plot(ax_p_cl_3C, t_best_3C, p1_best_3C/1e5, 'r-', 'LineWidth', 1.5, 'DisplayName','p_1 closed-loop');
h_p2_cl_3C = plot(ax_p_cl_3C, t_best_3C, p2_best_3C/1e5, 'r--', 'LineWidth', 1.5, 'DisplayName','p_2 closed-loop');
xlabel(ax_p_cl_3C, 'Time [s]', 'Interpreter','tex');
ylabel(ax_p_cl_3C, 'Pressure [bar]', 'Interpreter','tex');
title(ax_p_cl_3C, sprintf('Closed-loop loaded chamber pressures, %s', best_controller_3C_name), 'Interpreter','tex');
xlim(ax_p_cl_3C, [0 10]);

lgd = legend([h_p1_ol_3C h_p2_ol_3C h_p1_cl_3C h_p2_cl_3C], 'Orientation','horizontal', 'NumColumns',4, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3C_pressures = fullfile(figure_path, 'fig_4_10_task3C_loaded_hydraulic_pressures.pdf');
disable_interactivity(fig_task3C_pressures);
exportgraphics(fig_task3C_pressures, file_task3C_pressures, 'ContentType','vector');

part4_task3C_data = struct();
part4_task3C_data.description = 'Part IV Task 3C - Servo valve with loaded hydraulic piston and quarter-car payload';
part4_task3C_data.selected_system.ps_bar = ps_bar;
part4_task3C_data.selected_system.ps_Pa = ps_Pa;
part4_task3C_data.selected_system.cylinder = cyl_name;
part4_task3C_data.selected_system.valve = valve_name;
part4_task3C_data.model.A8_open = A8_open;
part4_task3C_data.model.B8 = B8;
part4_task3C_data.model.state_vector = "[Dp1; Dp2; Dxp; Dvp; Dxv; Dvv; Dxa; Dva]";
part4_task3C_data.payload.mp_kg = mp;
part4_task3C_data.payload.ma_kg = ma;
part4_task3C_data.payload.m_static_kg = m_static;
part4_task3C_data.payload.ka_N_m = ka;
part4_task3C_data.payload.da_N_s_m = da;
part4_task3C_data.input.u_amp = u_amp_3C;
part4_task3C_data.input.f_input_Hz = f_input_3C_Hz;
part4_task3C_data.input.omega_input = omega_input_3C;
part4_task3C_data.input.t_final = t_final_3C;
part4_task3C_data.input.t_ss_start = t_ss_start_3C;
part4_task3C_data.open_loop.t = t_open_3C;
part4_task3C_data.open_loop.X = X_open_3C;
part4_task3C_data.open_loop.u = u_open_3C;
part4_task3C_data.open_loop.p1 = p1_open_3C;
part4_task3C_data.open_loop.p2 = p2_open_3C;
part4_task3C_data.open_loop.xp = xp_open_3C;
part4_task3C_data.open_loop.xa = xa_open_3C;
part4_task3C_data.open_loop.xp_amp_ss = xp_open_3C_amp_ss;
part4_task3C_data.open_loop.xa_amp_ss = xa_open_3C_amp_ss;
part4_task3C_data.open_loop.gain_xp_per_V = gain_xp_per_V_open_3C;
part4_task3C_data.closed_loop.Controller1.name = '8-state LQR conservative';
part4_task3C_data.closed_loop.Controller1.G = G_lqr8_1;
part4_task3C_data.closed_loop.Controller1.Gref_1Hz = Gref_1Hz_8_1;
part4_task3C_data.closed_loop.Controller1.t = t_lqr8_1;
part4_task3C_data.closed_loop.Controller1.X = X_lqr8_1;
part4_task3C_data.closed_loop.Controller1.r = r_lqr8_1;
part4_task3C_data.closed_loop.Controller1.e = e_lqr8_1;
part4_task3C_data.closed_loop.Controller1.u = u_lqr8_1;
part4_task3C_data.closed_loop.Controller1.xp_amp_ss = xp_lqr8_1_amp_ss;
part4_task3C_data.closed_loop.Controller1.xa_amp_ss = xa_lqr8_1_amp_ss;
part4_task3C_data.closed_loop.Controller1.rms_error = rms_error_lqr8_1;
part4_task3C_data.closed_loop.Controller1.u_abs_max = u_lqr8_1_abs_max;
part4_task3C_data.closed_loop.Controller2.name = '8-state LQR aggressive';
part4_task3C_data.closed_loop.Controller2.G = G_lqr8_2;
part4_task3C_data.closed_loop.Controller2.Gref_1Hz = Gref_1Hz_8_2;
part4_task3C_data.closed_loop.Controller2.t = t_lqr8_2;
part4_task3C_data.closed_loop.Controller2.X = X_lqr8_2;
part4_task3C_data.closed_loop.Controller2.r = r_lqr8_2;
part4_task3C_data.closed_loop.Controller2.e = e_lqr8_2;
part4_task3C_data.closed_loop.Controller2.u = u_lqr8_2;
part4_task3C_data.closed_loop.Controller2.xp_amp_ss = xp_lqr8_2_amp_ss;
part4_task3C_data.closed_loop.Controller2.xa_amp_ss = xa_lqr8_2_amp_ss;
part4_task3C_data.closed_loop.Controller2.rms_error = rms_error_lqr8_2;
part4_task3C_data.closed_loop.Controller2.u_abs_max = u_lqr8_2_abs_max;
part4_task3C_data.closed_loop.best.name = best_controller_3C_name;
part4_task3C_data.closed_loop.best.G = G_best_3C;
part4_task3C_data.closed_loop.best.Gref_1Hz = Gref_best_3C;
part4_task3C_data.closed_loop.best.t = t_best_3C;
part4_task3C_data.closed_loop.best.X = X_best_3C;
part4_task3C_data.closed_loop.best.r = r_best_3C;
part4_task3C_data.closed_loop.best.e = e_best_3C;
part4_task3C_data.closed_loop.best.u = u_best_3C;
part4_task3C_data.closed_loop.best.p1 = p1_best_3C;
part4_task3C_data.closed_loop.best.p2 = p2_best_3C;
part4_task3C_data.closed_loop.best.xp = xp_best_3C;
part4_task3C_data.closed_loop.best.xa = xa_best_3C;
part4_task3C_data.closed_loop.best.rms_error = rms_error_best_3C;
part4_task3C_data.closed_loop.best.u_abs_max = u_best_3C_abs_max;
part4_task3C_data.tables.OpenLoop = Task3COpenLoopTable;
part4_task3C_data.tables.ClosedLoop = Task3CClosedLoopTable;
part4_task3C_data.figures.response = file_task3C_response;
part4_task3C_data.figures.error_voltage = file_task3C_error_u;
part4_task3C_data.figures.pressures = file_task3C_pressures;

task3C_file = fullfile(data_part4_path, 'part4_task3C_loaded_hydraulic_piston_quarter_car.mat');
save(task3C_file, 'part4_task3C_data');
writetable(Task3COpenLoopTable, fullfile(data_part4_path, 'part4_task3C_open_loop_loaded_table.csv'));
writetable(Task3CClosedLoopTable, fullfile(data_part4_path, 'part4_task3C_closed_loop_loaded_table.csv'));

fprintf('\nTask 3C data saved\n%s\n', task3C_file);

%% 19. Task 3D excitation at the quarter-car natural frequency

fprintf('\nTask 3D excitation at the quarter-car natural frequency\n');

mode_index_3D = 1;
f_input_3D_Hz = f_n_qc(mode_index_3D);
omega_input_3D = 2*pi*f_input_3D_Hz;
u_amp_3D = 1.0;
n_periods_3D = 20;
t_final_3D = n_periods_3D/f_input_3D_Hz;
tspan_task3D = [0 t_final_3D];
X0_8_3D = zeros(8,1);
u_cmd_3D_fun = @(t) u_amp_3D*sin(omega_input_3D*t);
opts_task3D = odeset('RelTol',1e-8,'AbsTol',1e-10,'MaxStep',1e-3);
C_xp8 = [0 0 1 0 0 0 0 0];

fprintf('\nTask 3D input signal\n');
fprintf('Quarter-car mode used = %s\n', ModeName(mode_index_3D));
fprintf('u_amp = %.3f V\n', u_amp_3D);
fprintf('f_input = %.6f Hz\n', f_input_3D_Hz);

ode_open_8_3D = @(t,X) A8_open*X + B8*u_cmd_3D_fun(t);
[t_open_3D, X_open_3D] = ode15s(ode_open_8_3D, tspan_task3D, X0_8_3D, opts_task3D);

u_open_3D = u_amp_3D*sin(omega_input_3D*t_open_3D);
p1_open_3D = P10_loaded + X_open_3D(:,1);
p2_open_3D = P20_loaded + X_open_3D(:,2);
xp_open_3D = X_open_3D(:,3);
xcar_open_3D = X_open_3D(:,7);

T_input_3D = 1/f_input_3D_Hz;
t_ss_start_3D = t_final_3D - 3*T_input_3D;
idx_open_3D_ss = t_open_3D >= t_ss_start_3D;

xp_open_3D_amp_ss = 0.5*(max(xp_open_3D(idx_open_3D_ss)) - min(xp_open_3D(idx_open_3D_ss)));
xcar_open_3D_amp_ss = 0.5*(max(xcar_open_3D(idx_open_3D_ss)) - min(xcar_open_3D(idx_open_3D_ss)));
u_open_3D_amp_ss = 0.5*(max(u_open_3D(idx_open_3D_ss)) - min(u_open_3D(idx_open_3D_ss)));
gain_xp_per_V_open_3D = xp_open_3D_amp_ss/u_open_3D_amp_ss;
gain_xcar_per_V_open_3D = xcar_open_3D_amp_ss/u_open_3D_amp_ss;

r_amp_3D = xp_open_3D_amp_ss;
r_3D_fun = @(t) r_amp_3D*sin(omega_input_3D*t);

A8_cl_1 = A8_open - B8*G_lqr8_1;
A8_cl_2 = A8_open - B8*G_lqr8_2;
Sx8 = diag(x_scale);
A8_cl_1_s = Sx8 \ A8_cl_1 * Sx8;
A8_cl_2_s = Sx8 \ A8_cl_2 * Sx8;
B8_s = Sx8 \ B8;
C_xp8_s = C_xp8 * Sx8;

H_qc_8_1 = C_xp8_s*((1i*omega_input_3D*I8 - A8_cl_1_s)\B8_s);
H_qc_8_2 = C_xp8_s*((1i*omega_input_3D*I8 - A8_cl_2_s)\B8_s);

Gref_qc_8_1 = 1/abs(H_qc_8_1);
Gref_qc_8_2 = 1/abs(H_qc_8_2);
phase_qc_8_1_deg = angle(H_qc_8_1)*180/pi;
phase_qc_8_2_deg = angle(H_qc_8_2)*180/pi;

ode_LQR8_1_3D = @(t,X) A8_cl_1*X + B8*Gref_qc_8_1*r_3D_fun(t);
ode_LQR8_2_3D = @(t,X) A8_cl_2*X + B8*Gref_qc_8_2*r_3D_fun(t);

[t_lqr8_1_3D, X_lqr8_1_3D] = ode15s(ode_LQR8_1_3D, tspan_task3D, X0_8_3D, opts_task3D);
[t_lqr8_2_3D, X_lqr8_2_3D] = ode15s(ode_LQR8_2_3D, tspan_task3D, X0_8_3D, opts_task3D);

r_lqr8_1_3D = r_amp_3D*sin(omega_input_3D*t_lqr8_1_3D);
r_lqr8_2_3D = r_amp_3D*sin(omega_input_3D*t_lqr8_2_3D);
xp_lqr8_1_3D = X_lqr8_1_3D(:,3);
xp_lqr8_2_3D = X_lqr8_2_3D(:,3);
xcar_lqr8_1_3D = X_lqr8_1_3D(:,7);
xcar_lqr8_2_3D = X_lqr8_2_3D(:,7);
p1_lqr8_1_3D = P10_loaded + X_lqr8_1_3D(:,1);
p2_lqr8_1_3D = P20_loaded + X_lqr8_1_3D(:,2);
p1_lqr8_2_3D = P10_loaded + X_lqr8_2_3D(:,1);
p2_lqr8_2_3D = P20_loaded + X_lqr8_2_3D(:,2);
u_lqr8_1_3D = Gref_qc_8_1*r_lqr8_1_3D - X_lqr8_1_3D*G_lqr8_1.';
u_lqr8_2_3D = Gref_qc_8_2*r_lqr8_2_3D - X_lqr8_2_3D*G_lqr8_2.';
e_lqr8_1_3D = r_lqr8_1_3D - xp_lqr8_1_3D;
e_lqr8_2_3D = r_lqr8_2_3D - xp_lqr8_2_3D;

idx_lqr8_1_3D_ss = t_lqr8_1_3D >= t_ss_start_3D;
idx_lqr8_2_3D_ss = t_lqr8_2_3D >= t_ss_start_3D;

xp_lqr8_1_3D_amp_ss = 0.5*(max(xp_lqr8_1_3D(idx_lqr8_1_3D_ss)) - min(xp_lqr8_1_3D(idx_lqr8_1_3D_ss)));
xp_lqr8_2_3D_amp_ss = 0.5*(max(xp_lqr8_2_3D(idx_lqr8_2_3D_ss)) - min(xp_lqr8_2_3D(idx_lqr8_2_3D_ss)));
xcar_lqr8_1_3D_amp_ss = 0.5*(max(xcar_lqr8_1_3D(idx_lqr8_1_3D_ss)) - min(xcar_lqr8_1_3D(idx_lqr8_1_3D_ss)));
xcar_lqr8_2_3D_amp_ss = 0.5*(max(xcar_lqr8_2_3D(idx_lqr8_2_3D_ss)) - min(xcar_lqr8_2_3D(idx_lqr8_2_3D_ss)));
r_lqr8_1_3D_amp_ss = 0.5*(max(r_lqr8_1_3D(idx_lqr8_1_3D_ss)) - min(r_lqr8_1_3D(idx_lqr8_1_3D_ss)));
r_lqr8_2_3D_amp_ss = 0.5*(max(r_lqr8_2_3D(idx_lqr8_2_3D_ss)) - min(r_lqr8_2_3D(idx_lqr8_2_3D_ss)));
tracking_gain_lqr8_1_3D = xp_lqr8_1_3D_amp_ss/r_lqr8_1_3D_amp_ss;
tracking_gain_lqr8_2_3D = xp_lqr8_2_3D_amp_ss/r_lqr8_2_3D_amp_ss;
rms_error_lqr8_1_3D = sqrt(mean(e_lqr8_1_3D(idx_lqr8_1_3D_ss).^2));
rms_error_lqr8_2_3D = sqrt(mean(e_lqr8_2_3D(idx_lqr8_2_3D_ss).^2));
u_lqr8_1_3D_abs_max = max(abs(u_lqr8_1_3D));
u_lqr8_2_3D_abs_max = max(abs(u_lqr8_2_3D));

if rms_error_lqr8_2_3D <= rms_error_lqr8_1_3D
    best_controller_3D_name = "8-state LQR aggressive";
    t_best_3D = t_lqr8_2_3D; X_best_3D = X_lqr8_2_3D; r_best_3D = r_lqr8_2_3D;
    xp_best_3D = xp_lqr8_2_3D; xcar_best_3D = xcar_lqr8_2_3D; e_best_3D = e_lqr8_2_3D;
    u_best_3D = u_lqr8_2_3D; p1_best_3D = p1_lqr8_2_3D; p2_best_3D = p2_lqr8_2_3D;
    G_best_3D = G_lqr8_2; Gref_best_3D = Gref_qc_8_2;
    rms_error_best_3D = rms_error_lqr8_2_3D; xp_best_3D_amp_ss = xp_lqr8_2_3D_amp_ss;
    xcar_best_3D_amp_ss = xcar_lqr8_2_3D_amp_ss; u_best_3D_abs_max = u_lqr8_2_3D_abs_max;
else
    best_controller_3D_name = "8-state LQR conservative";
    t_best_3D = t_lqr8_1_3D; X_best_3D = X_lqr8_1_3D; r_best_3D = r_lqr8_1_3D;
    xp_best_3D = xp_lqr8_1_3D; xcar_best_3D = xcar_lqr8_1_3D; e_best_3D = e_lqr8_1_3D;
    u_best_3D = u_lqr8_1_3D; p1_best_3D = p1_lqr8_1_3D; p2_best_3D = p2_lqr8_1_3D;
    G_best_3D = G_lqr8_1; Gref_best_3D = Gref_qc_8_1;
    rms_error_best_3D = rms_error_lqr8_1_3D; xp_best_3D_amp_ss = xp_lqr8_1_3D_amp_ss;
    xcar_best_3D_amp_ss = xcar_lqr8_1_3D_amp_ss; u_best_3D_abs_max = u_lqr8_1_3D_abs_max;
end

fprintf('\nSelected best controller for Task 3D = %s\n', best_controller_3D_name);
fprintf('RMS tracking error = %.6e m = %.6f mm\n', rms_error_best_3D, rms_error_best_3D*1e3);
fprintf('max |u(t)| = %.6f V\n', u_best_3D_abs_max);

Task3DOpenLoopTable = table( ...
    valve_name, cyl_name, ps_bar, string(ModeName(mode_index_3D)), ...
    f_input_3D_Hz, omega_input_3D, u_amp_3D, mp, ma, m_static, ...
    xp_open_3D_amp_ss, xp_open_3D_amp_ss*1e3, ...
    xcar_open_3D_amp_ss, xcar_open_3D_amp_ss*1e3, ...
    gain_xp_per_V_open_3D, gain_xp_per_V_open_3D*1e3, ...
    gain_xcar_per_V_open_3D, gain_xcar_per_V_open_3D*1e3, ...
    min(p1_open_3D)/1e5, max(p1_open_3D)/1e5, ...
    min(p2_open_3D)/1e5, max(p2_open_3D)/1e5, ...
    'VariableNames', { ...
        'Valve', 'Cylinder', 'SupplyPressure_bar', 'ExcitedMode', ...
        'InputFrequency_Hz', 'InputOmega_rad_s', 'InputAmplitude_V', ...
        'mp_kg', 'ma_kg', 'm_static_kg', ...
        'OpenLoop_xpAmplitude_m', 'OpenLoop_xpAmplitude_mm', ...
        'OpenLoop_xcarAmplitude_m', 'OpenLoop_xcarAmplitude_mm', ...
        'OpenLoop_xpGain_m_per_V', 'OpenLoop_xpGain_mm_per_V', ...
        'OpenLoop_xcarGain_m_per_V', 'OpenLoop_xcarGain_mm_per_V', ...
        'OpenLoop_p1_min_bar', 'OpenLoop_p1_max_bar', ...
        'OpenLoop_p2_min_bar', 'OpenLoop_p2_max_bar'});

Task3DClosedLoopTable = table( ...
    ["8-state LQR conservative"; "8-state LQR aggressive"], ...
    [Gref_qc_8_1; Gref_qc_8_2], ...
    [phase_qc_8_1_deg; phase_qc_8_2_deg], ...
    [xp_lqr8_1_3D_amp_ss; xp_lqr8_2_3D_amp_ss], ...
    [xp_lqr8_1_3D_amp_ss; xp_lqr8_2_3D_amp_ss]*1e3, ...
    [xcar_lqr8_1_3D_amp_ss; xcar_lqr8_2_3D_amp_ss], ...
    [xcar_lqr8_1_3D_amp_ss; xcar_lqr8_2_3D_amp_ss]*1e3, ...
    [tracking_gain_lqr8_1_3D; tracking_gain_lqr8_2_3D], ...
    [rms_error_lqr8_1_3D; rms_error_lqr8_2_3D], ...
    [rms_error_lqr8_1_3D; rms_error_lqr8_2_3D]*1e3, ...
    [u_lqr8_1_3D_abs_max; u_lqr8_2_3D_abs_max], ...
    [u_lqr8_1_3D_abs_max <= u_max; u_lqr8_2_3D_abs_max <= u_max], ...
    'VariableNames', { ...
        'Controller', 'Gref_qc_V_per_m', 'ClosedLoopPhase_qc_deg', ...
        'ClosedLoop_xpAmplitude_m', 'ClosedLoop_xpAmplitude_mm', ...
        'ClosedLoop_xcarAmplitude_m', 'ClosedLoop_xcarAmplitude_mm', ...
        'TrackingAmplitudeRatio', 'RMS_tracking_error_m', ...
        'RMS_tracking_error_mm', 'Max_abs_control_voltage_V', ...
        'Voltage_within_limit'});

disp(' ');
disp('Task 3D open-loop quarter-car frequency table');
disp(Task3DOpenLoopTable);

disp(' ');
disp('Task 3D closed-loop quarter-car frequency table');
disp(Task3DClosedLoopTable);

idx_best_3D_ss = t_best_3D >= t_ss_start_3D;
xp_open_3D_ac = xp_open_3D - mean(xp_open_3D(idx_open_3D_ss));
xcar_open_3D_ac = xcar_open_3D - mean(xcar_open_3D(idx_open_3D_ss));
xcar_best_3D_ac = xcar_best_3D - mean(xcar_best_3D(idx_best_3D_ss));

fig_task3D_response = figure('Color','w');
tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

ax_ol_3D = nexttile;
hold(ax_ol_3D,'on'); box(ax_ol_3D,'on');
yyaxis(ax_ol_3D, 'left');
h_u_3D = plot(ax_ol_3D, t_open_3D, u_open_3D, 'k--', 'LineWidth', 1.0, 'DisplayName','u_{cmd}(t)');
ylabel(ax_ol_3D, 'Voltage [V]', 'Interpreter','tex'); ax_ol_3D.YAxis(1).Color = 'k'; ylim(ax_ol_3D, [-1.5 1.5]);
yyaxis(ax_ol_3D, 'right');
h_xp_ol_3D = plot(ax_ol_3D, t_open_3D, xp_open_3D_ac*1e3, 'b-', 'LineWidth', 1.5, 'DisplayName','x_p - mean(x_p), open-loop');
ylabel(ax_ol_3D, 'x_p [mm]', 'Interpreter','tex'); ax_ol_3D.YAxis(2).Color = 'b';
xlabel(ax_ol_3D, 'Time [s]', 'Interpreter','tex');
title(ax_ol_3D, sprintf('Open-loop response at quarter-car frequency: f = %.3f Hz', f_input_3D_Hz), 'Interpreter','tex');
xlim(ax_ol_3D, [0 10]);

ax_cl_3D = nexttile;
hold(ax_cl_3D,'on'); box(ax_cl_3D,'on');
h_ref_3D = plot(ax_cl_3D, t_best_3D, r_best_3D*1e3, '--', 'Color', [0 0.5 0], 'LineWidth', 1.3, 'DisplayName','reference r(t)');
h_xp_cl_3D = plot(ax_cl_3D, t_best_3D, xp_best_3D*1e3, 'r-', 'LineWidth', 1.6, 'DisplayName',sprintf('x_p(t), %s', best_controller_3D_name));
xlabel(ax_cl_3D, 'Time [s]', 'Interpreter','tex');
ylabel(ax_cl_3D, 'x_p [mm]', 'Interpreter','tex');
title(ax_cl_3D, 'Closed-loop piston tracking at quarter-car frequency', 'Interpreter','tex');
xlim(ax_cl_3D, [0 10]);

ax_xcar_3D = nexttile;
hold(ax_xcar_3D,'on'); box(ax_xcar_3D,'on');
h_xcar_ol_3D = plot(ax_xcar_3D, t_open_3D, xcar_open_3D_ac*1e3, 'b--', 'LineWidth', 1.4, 'DisplayName','x_{car}(t)-mean(x_{car}), open-loop');
h_xcar_cl_3D = plot(ax_xcar_3D, t_best_3D, xcar_best_3D_ac*1e3, 'r:', 'LineWidth', 1.5, 'DisplayName','x_{car}(t)-mean(x_{car}), closed-loop');
xlabel(ax_xcar_3D, 'Time [s]', 'Interpreter','tex');
ylabel(ax_xcar_3D, 'x_{car} [mm]', 'Interpreter','tex');
title(ax_xcar_3D, 'Vehicle displacement comparison', 'Interpreter','tex');
xlim(ax_xcar_3D, [0 10]);

lgd = legend([h_u_3D h_xp_ol_3D h_ref_3D h_xp_cl_3D h_xcar_ol_3D h_xcar_cl_3D], 'Orientation','horizontal', 'NumColumns',2, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3D_response = fullfile(figure_path, 'fig_4_11_task3D_open_closed_quarter_car_frequency_response.pdf');
disable_interactivity(fig_task3D_response);
exportgraphics(fig_task3D_response, file_task3D_response, 'ContentType','vector');

fig_task3D_error_u = figure('Color','w');
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');

ax_err_3D = nexttile;
hold(ax_err_3D,'on'); box(ax_err_3D,'on');
h_err_3D = plot(ax_err_3D, t_best_3D, e_best_3D*1e3, 'b-', 'LineWidth', 1.5, 'DisplayName','e(t)=r(t)-x_p(t)');
yline(ax_err_3D, 0, 'k:', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_err_3D, 'Time [s]', 'Interpreter','tex');
ylabel(ax_err_3D, 'Tracking error [mm]', 'Interpreter','tex');
title(ax_err_3D, sprintf('Closed-loop tracking error at f_{qc}, RMS_{ss} = %.4f mm', rms_error_best_3D*1e3), 'Interpreter','tex');
xlim(ax_err_3D, [0 10]);

ax_u_3D = nexttile;
hold(ax_u_3D,'on'); box(ax_u_3D,'on');
h_u_best_3D = plot(ax_u_3D, t_best_3D, u_best_3D, 'Color', [0 0.5 0], 'LineWidth', 1.5, 'DisplayName',sprintf('u(t), %s', best_controller_3D_name));
h_ulim_3D = yline(ax_u_3D, u_max, 'r--', 'LineWidth', 1.0, 'DisplayName','voltage limit');
yline(ax_u_3D, -u_max, 'r--', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_u_3D, 'Time [s]', 'Interpreter','tex');
ylabel(ax_u_3D, 'Control voltage u(t) [V]', 'Interpreter','tex');
title(ax_u_3D, 'Required control voltage at quarter-car natural frequency', 'Interpreter','tex');
xlim(ax_u_3D, [0 10]);

lgd = legend([h_err_3D h_u_best_3D h_ulim_3D], 'Orientation','horizontal', 'NumColumns',3, 'Interpreter','tex');
lgd.Layout.Tile = 'south'; lgd.Box = 'on'; lgd.FontName = 'Courier New';

file_task3D_error_u = fullfile(figure_path, 'fig_4_12_task3D_tracking_error_and_control_voltage.pdf');
disable_interactivity(fig_task3D_error_u);
exportgraphics(fig_task3D_error_u, file_task3D_error_u, 'ContentType','vector');

part4_task3D_data = struct();
part4_task3D_data.description = 'Part IV Task 3D - Excitation at the quarter-car natural frequency';
part4_task3D_data.selected_system.ps_bar = ps_bar;
part4_task3D_data.selected_system.ps_Pa = ps_Pa;
part4_task3D_data.selected_system.cylinder = cyl_name;
part4_task3D_data.selected_system.valve = valve_name;
part4_task3D_data.model.A8_open = A8_open;
part4_task3D_data.model.B8 = B8;
part4_task3D_data.model.state_vector = "[Dp1; Dp2; Dxp; Dvp; Dxv; Dvv; Dxa; Dva]";
part4_task3D_data.quarter_car.mode_index = mode_index_3D;
part4_task3D_data.quarter_car.mode_name = ModeName(mode_index_3D);
part4_task3D_data.quarter_car.f_input_Hz = f_input_3D_Hz;
part4_task3D_data.quarter_car.omega_input_rad_s = omega_input_3D;
part4_task3D_data.input.u_amp = u_amp_3D;
part4_task3D_data.input.t_final = t_final_3D;
part4_task3D_data.input.t_ss_start = t_ss_start_3D;
part4_task3D_data.open_loop.t = t_open_3D;
part4_task3D_data.open_loop.X = X_open_3D;
part4_task3D_data.open_loop.u = u_open_3D;
part4_task3D_data.open_loop.p1 = p1_open_3D;
part4_task3D_data.open_loop.p2 = p2_open_3D;
part4_task3D_data.open_loop.xp = xp_open_3D;
part4_task3D_data.open_loop.xcar = xcar_open_3D;
part4_task3D_data.open_loop.xp_amp_ss = xp_open_3D_amp_ss;
part4_task3D_data.open_loop.xcar_amp_ss = xcar_open_3D_amp_ss;
part4_task3D_data.open_loop.gain_xp_per_V = gain_xp_per_V_open_3D;
part4_task3D_data.open_loop.gain_xcar_per_V = gain_xcar_per_V_open_3D;
part4_task3D_data.closed_loop.Controller1.name = '8-state LQR conservative';
part4_task3D_data.closed_loop.Controller1.G = G_lqr8_1;
part4_task3D_data.closed_loop.Controller1.Gref_qc = Gref_qc_8_1;
part4_task3D_data.closed_loop.Controller1.phase_qc_deg = phase_qc_8_1_deg;
part4_task3D_data.closed_loop.Controller1.t = t_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.X = X_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.r = r_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.e = e_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.u = u_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.xp = xp_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.xcar = xcar_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.rms_error = rms_error_lqr8_1_3D;
part4_task3D_data.closed_loop.Controller1.u_abs_max = u_lqr8_1_3D_abs_max;
part4_task3D_data.closed_loop.Controller2.name = '8-state LQR aggressive';
part4_task3D_data.closed_loop.Controller2.G = G_lqr8_2;
part4_task3D_data.closed_loop.Controller2.Gref_qc = Gref_qc_8_2;
part4_task3D_data.closed_loop.Controller2.phase_qc_deg = phase_qc_8_2_deg;
part4_task3D_data.closed_loop.Controller2.t = t_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.X = X_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.r = r_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.e = e_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.u = u_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.xp = xp_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.xcar = xcar_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.rms_error = rms_error_lqr8_2_3D;
part4_task3D_data.closed_loop.Controller2.u_abs_max = u_lqr8_2_3D_abs_max;
part4_task3D_data.closed_loop.best.name = best_controller_3D_name;
part4_task3D_data.closed_loop.best.G = G_best_3D;
part4_task3D_data.closed_loop.best.Gref_qc = Gref_best_3D;
part4_task3D_data.closed_loop.best.t = t_best_3D;
part4_task3D_data.closed_loop.best.X = X_best_3D;
part4_task3D_data.closed_loop.best.r = r_best_3D;
part4_task3D_data.closed_loop.best.e = e_best_3D;
part4_task3D_data.closed_loop.best.u = u_best_3D;
part4_task3D_data.closed_loop.best.p1 = p1_best_3D;
part4_task3D_data.closed_loop.best.p2 = p2_best_3D;
part4_task3D_data.closed_loop.best.xp = xp_best_3D;
part4_task3D_data.closed_loop.best.xcar = xcar_best_3D;
part4_task3D_data.closed_loop.best.rms_error = rms_error_best_3D;
part4_task3D_data.closed_loop.best.u_abs_max = u_best_3D_abs_max;
part4_task3D_data.tables.OpenLoop = Task3DOpenLoopTable;
part4_task3D_data.tables.ClosedLoop = Task3DClosedLoopTable;
part4_task3D_data.figures.response = file_task3D_response;
part4_task3D_data.figures.error_voltage = file_task3D_error_u;

task3D_file = fullfile(data_part4_path, 'part4_task3D_quarter_car_natural_frequency_excitation.mat');
save(task3D_file, 'part4_task3D_data');
writetable(Task3DOpenLoopTable, fullfile(data_part4_path, 'part4_task3D_open_loop_quarter_car_frequency_table.csv'));
writetable(Task3DClosedLoopTable, fullfile(data_part4_path, 'part4_task3D_closed_loop_quarter_car_frequency_table.csv'));

fprintf('\nTask 3D data saved\n%s\n', task3D_file);

%% 20. Task 3E frequency response and amplitude attenuation

fprintf('\nTask 3E frequency response and amplitude attenuation\n');

C_xp8   = [0 0 1 0 0 0 0 0];
C_xcar8 = [0 0 0 0 0 0 1 0];

f_min_3E = 0.10;
f_max_3E = 50.0;
n_freq_3E = 600;
f_vec_3E = logspace(log10(f_min_3E), log10(f_max_3E), n_freq_3E).';
omega_vec_3E = 2*pi*f_vec_3E;
u_amp_3E = 1.0;
u_limit_3E = 10.0;

I8 = eye(8);
Sx8 = diag(x_scale);
A8_open_s = Sx8 \ A8_open * Sx8;
B8_s = Sx8 \ B8;
C_xp8_s   = C_xp8*Sx8;
C_xcar8_s = C_xcar8*Sx8;

H_xp_3E = zeros(n_freq_3E,1);
H_xcar_3E = zeros(n_freq_3E,1);

for k = 1:n_freq_3E
    jwI_minus_A = 1i*omega_vec_3E(k)*I8 - A8_open_s;
    H_xp_3E(k) = C_xp8_s*(jwI_minus_A\B8_s);
    H_xcar_3E(k) = C_xcar8_s*(jwI_minus_A\B8_s);
end

xp_gain_m_per_V_3E = abs(H_xp_3E);
xcar_gain_m_per_V_3E = abs(H_xcar_3E);
xp_amp_m_3E = xp_gain_m_per_V_3E*u_amp_3E;
xcar_amp_m_3E = xcar_gain_m_per_V_3E*u_amp_3E;
xp_gain_mm_per_V_3E = xp_gain_m_per_V_3E*1e3;
xcar_gain_mm_per_V_3E = xcar_gain_m_per_V_3E*1e3;
xp_amp_mm_3E = xp_amp_m_3E*1e3;
xcar_amp_mm_3E = xcar_amp_m_3E*1e3;
phase_xp_deg_3E = angle(H_xp_3E)*180/pi;
phase_xcar_deg_3E = angle(H_xcar_3E)*180/pi;

f_ref_3E = 1.0;
omega_ref_3E = 2*pi*f_ref_3E;
H_xp_ref_3E = C_xp8_s*((1i*omega_ref_3E*I8 - A8_open_s)\B8_s);
xp_gain_ref_m_per_V_3E = abs(H_xp_ref_3E);
xp_gain_ref_mm_per_V_3E = xp_gain_ref_m_per_V_3E*1e3;
xp_amp_ref_m_3E = xp_gain_ref_m_per_V_3E*u_amp_3E;
xp_amp_ref_mm_3E = xp_amp_ref_m_3E*1e3;
attenuation_ratio_3E = xp_amp_m_3E/xp_amp_ref_m_3E;
attenuation_dB_3E = 20*log10(attenuation_ratio_3E);
u_required_for_ref_xp_3E = xp_amp_ref_m_3E ./ xp_gain_m_per_V_3E;
idx_within_voltage_limit_3E = u_required_for_ref_xp_3E <= u_limit_3E;

if any(idx_within_voltage_limit_3E)
    f_comp_max_3E = max(f_vec_3E(idx_within_voltage_limit_3E));
else
    f_comp_max_3E = NaN;
end

idx_minus3 = find(attenuation_dB_3E <= -3, 1, 'first');
idx_minus6 = find(attenuation_dB_3E <= -6, 1, 'first');
idx_minus20 = find(attenuation_dB_3E <= -20, 1, 'first');

f_minus3_3E = NaN;
f_minus6_3E = NaN;
f_minus20_3E = NaN;

if ~isempty(idx_minus3)
    f_minus3_3E = f_vec_3E(idx_minus3);
end
if ~isempty(idx_minus6)
    f_minus6_3E = f_vec_3E(idx_minus6);
end
if ~isempty(idx_minus20)
    f_minus20_3E = f_vec_3E(idx_minus20);
end

fprintf('\nTask 3E frequency response settings\n');
fprintf('Frequency range = %.3f to %.3f Hz\n', f_min_3E, f_max_3E);
fprintf('Input amplitude = %.3f V\n', u_amp_3E);
fprintf('Voltage limit = %.3f V\n', u_limit_3E);
fprintf('Reference frequency = %.3f Hz\n', f_ref_3E);
fprintf('Reference xp gain = %.6e m/V = %.6f mm/V\n', xp_gain_ref_m_per_V_3E, xp_gain_ref_mm_per_V_3E);
fprintf('-3 dB frequency = %.6f Hz\n', f_minus3_3E);
fprintf('-6 dB frequency = %.6f Hz\n', f_minus6_3E);
fprintf('-20 dB frequency = %.6f Hz\n', f_minus20_3E);
fprintf('Max frequency compensated within +/-10 V = %.6f Hz\n', f_comp_max_3E);

f_selected_3E = unique([0.5; 1.0; f_n_qc(1); 2.0; 5.0; 10.0; 20.0; 50.0]);
n_selected_3E = numel(f_selected_3E);

xp_gain_sel_mm_per_V = zeros(n_selected_3E,1);
xcar_gain_sel_mm_per_V = zeros(n_selected_3E,1);
xp_amp_sel_mm = zeros(n_selected_3E,1);
xcar_amp_sel_mm = zeros(n_selected_3E,1);
attenuation_sel_dB = zeros(n_selected_3E,1);
phase_xp_sel_deg = zeros(n_selected_3E,1);
u_required_sel_V = zeros(n_selected_3E,1);
within_limit_sel = false(n_selected_3E,1);

for k = 1:n_selected_3E
    [~, idx_near] = min(abs(f_vec_3E - f_selected_3E(k)));
    xp_gain_sel_mm_per_V(k) = xp_gain_mm_per_V_3E(idx_near);
    xcar_gain_sel_mm_per_V(k) = xcar_gain_mm_per_V_3E(idx_near);
    xp_amp_sel_mm(k) = xp_amp_mm_3E(idx_near);
    xcar_amp_sel_mm(k) = xcar_amp_mm_3E(idx_near);
    attenuation_sel_dB(k) = attenuation_dB_3E(idx_near);
    phase_xp_sel_deg(k) = phase_xp_deg_3E(idx_near);
    u_required_sel_V(k) = u_required_for_ref_xp_3E(idx_near);
    within_limit_sel(k) = u_required_sel_V(k) <= u_limit_3E;
end

Task3EFrequencyResponseTable = table( ...
    f_selected_3E, ...
    xp_gain_sel_mm_per_V, ...
    xcar_gain_sel_mm_per_V, ...
    xp_amp_sel_mm, ...
    xcar_amp_sel_mm, ...
    attenuation_sel_dB, ...
    phase_xp_sel_deg, ...
    u_required_sel_V, ...
    within_limit_sel, ...
    'VariableNames', { ...
        'Frequency_Hz', ...
        'xp_gain_mm_per_V', ...
        'xcar_gain_mm_per_V', ...
        'xp_amplitude_for_1V_mm', ...
        'xcar_amplitude_for_1V_mm', ...
        'xp_attenuation_relative_to_1Hz_dB', ...
        'xp_phase_deg', ...
        'Required_voltage_for_1Hz_xp_amplitude_V', ...
        'Voltage_within_10V_limit'});

Task3EAttenuationSummaryTable = table( ...
    f_ref_3E, ...
    xp_amp_ref_mm_3E, ...
    f_minus3_3E, ...
    f_minus6_3E, ...
    f_minus20_3E, ...
    f_comp_max_3E, ...
    'VariableNames', { ...
        'ReferenceFrequency_Hz', ...
        'Reference_xpAmplitude_1V_mm', ...
        'Minus3dB_frequency_Hz', ...
        'Minus6dB_frequency_Hz', ...
        'Minus20dB_frequency_Hz', ...
        'MaximumCompensableFrequency_10V_Hz'});

disp(' ');
disp('Task 3E selected frequency response table');
disp(Task3EFrequencyResponseTable);

disp(' ');
disp('Task 3E attenuation summary table');
disp(Task3EAttenuationSummaryTable);

fig_task3E_summary = figure('Color','w');
tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

ax_gain_3E = nexttile;
hold(ax_gain_3E,'on'); box(ax_gain_3E,'on');
h_xp_gain_3E = semilogx(ax_gain_3E, f_vec_3E, xp_gain_mm_per_V_3E, 'b-', 'LineWidth', 1.7, 'DisplayName','|x_p/u|');
h_xcar_gain_3E = semilogx(ax_gain_3E, f_vec_3E, xcar_gain_mm_per_V_3E, 'r--', 'LineWidth', 1.7, 'DisplayName','|x_{car}/u|');
h_ref_gain_3E = xline(ax_gain_3E, f_ref_3E, 'k:', 'LineWidth', 1.0, 'DisplayName','1 Hz reference');
h_ride_gain_3E = xline(ax_gain_3E, f_n_qc(1), 'm:', 'LineWidth', 1.0, 'DisplayName','Ride mode');
ylabel(ax_gain_3E, 'Gain [mm/V]', 'Interpreter','tex');
title(ax_gain_3E, 'Loaded open-loop displacement gain', 'Interpreter','tex');

ax_att_3E = nexttile;
hold(ax_att_3E,'on'); box(ax_att_3E,'on');
h_att_3E = semilogx(ax_att_3E, f_vec_3E, attenuation_dB_3E, 'Color', [0 0.5 0], 'LineWidth', 1.7, 'DisplayName','x_p attenuation');
h_m3_3E = yline(ax_att_3E, -3, 'b--', 'LineWidth', 1.0, 'DisplayName','-3 dB');
h_m6_3E = yline(ax_att_3E, -6, 'r--', 'LineWidth', 1.0, 'DisplayName','-6 dB');
xline(ax_att_3E, f_ref_3E, 'k:', 'LineWidth', 1.0, 'HandleVisibility','off');
xline(ax_att_3E, f_n_qc(1), 'm:', 'LineWidth', 1.0, 'HandleVisibility','off');
ylabel(ax_att_3E, 'Attenuation [dB]', 'Interpreter','tex');
title(ax_att_3E, 'Piston amplitude attenuation relative to 1 Hz', 'Interpreter','tex');

ax_voltage_3E = nexttile;
hold(ax_voltage_3E,'on'); box(ax_voltage_3E,'on');
h_u_req_3E = semilogx(ax_voltage_3E, f_vec_3E, u_required_for_ref_xp_3E, 'Color', [1 0.5 0], 'LineWidth', 1.7, 'DisplayName','u_{req}');
h_u_lim_3E = yline(ax_voltage_3E, u_limit_3E, 'k--', 'LineWidth', 1.0, 'DisplayName','10 V limit');
xline(ax_voltage_3E, f_ref_3E, 'k:', 'LineWidth', 1.0, 'HandleVisibility','off');
xline(ax_voltage_3E, f_n_qc(1), 'm:', 'LineWidth', 1.0, 'HandleVisibility','off');
xlabel(ax_voltage_3E, 'Input frequency [Hz]', 'Interpreter','tex');
ylabel(ax_voltage_3E, 'Required input [V]', 'Interpreter','tex');
title(ax_voltage_3E, 'Voltage required to maintain the 1 Hz piston amplitude', 'Interpreter','tex');

linkaxes([ax_gain_3E ax_att_3E ax_voltage_3E], 'x');
xlim(ax_gain_3E, [f_min_3E f_max_3E]);

lgd = legend([h_ref_gain_3E, h_ride_gain_3E, h_m3_3E, h_m6_3E, h_u_lim_3E, ...
    h_xp_gain_3E, h_xcar_gain_3E, h_att_3E, h_u_req_3E], ...
    'Orientation','horizontal', 'NumColumns',5, 'Interpreter','tex');
lgd.Layout.Tile = 'south';
lgd.Box = 'on';
lgd.FontName = 'Courier New';

file_task3E_summary = fullfile(figure_path, 'fig_4_13_task3E_frequency_response_attenuation_voltage.pdf');
disable_interactivity(fig_task3E_summary);
exportgraphics(fig_task3E_summary, file_task3E_summary, 'ContentType','vector');

part4_task3E_data = struct();
part4_task3E_data.description = 'Part IV Task 3E - Loaded open-loop frequency response and piston amplitude attenuation';
part4_task3E_data.selected_system.ps_bar = ps_bar;
part4_task3E_data.selected_system.ps_Pa = ps_Pa;
part4_task3E_data.selected_system.cylinder = cyl_name;
part4_task3E_data.selected_system.valve = valve_name;
part4_task3E_data.model.A8_open = A8_open;
part4_task3E_data.model.B8 = B8;
part4_task3E_data.model.C_xp8 = C_xp8;
part4_task3E_data.model.C_xcar8 = C_xcar8;
part4_task3E_data.model.state_vector = "[Dp1; Dp2; Dxp; Dvp; Dxv; Dvv; Dxa; Dva]";
part4_task3E_data.frequency.f_vec_Hz = f_vec_3E;
part4_task3E_data.frequency.omega_vec_rad_s = omega_vec_3E;
part4_task3E_data.frequency.f_ref_Hz = f_ref_3E;
part4_task3E_data.frequency.u_amp_V = u_amp_3E;
part4_task3E_data.frequency.u_limit_V = u_limit_3E;
part4_task3E_data.response.H_xp = H_xp_3E;
part4_task3E_data.response.H_xcar = H_xcar_3E;
part4_task3E_data.response.xp_gain_m_per_V = xp_gain_m_per_V_3E;
part4_task3E_data.response.xcar_gain_m_per_V = xcar_gain_m_per_V_3E;
part4_task3E_data.response.xp_amp_m = xp_amp_m_3E;
part4_task3E_data.response.xcar_amp_m = xcar_amp_m_3E;
part4_task3E_data.response.xp_phase_deg = phase_xp_deg_3E;
part4_task3E_data.response.xcar_phase_deg = phase_xcar_deg_3E;
part4_task3E_data.attenuation.reference_xp_amp_m = xp_amp_ref_m_3E;
part4_task3E_data.attenuation.reference_xp_amp_mm = xp_amp_ref_mm_3E;
part4_task3E_data.attenuation.attenuation_ratio = attenuation_ratio_3E;
part4_task3E_data.attenuation.attenuation_dB = attenuation_dB_3E;
part4_task3E_data.attenuation.f_minus3_Hz = f_minus3_3E;
part4_task3E_data.attenuation.f_minus6_Hz = f_minus6_3E;
part4_task3E_data.attenuation.f_minus20_Hz = f_minus20_3E;
part4_task3E_data.compensation.u_required_for_ref_xp = u_required_for_ref_xp_3E;
part4_task3E_data.compensation.f_comp_max_10V_Hz = f_comp_max_3E;
part4_task3E_data.tables.FrequencyResponse = Task3EFrequencyResponseTable;
part4_task3E_data.tables.AttenuationSummary = Task3EAttenuationSummaryTable;
part4_task3E_data.figure = file_task3E_summary;

task3E_file = fullfile(data_part4_path, 'part4_task3E_frequency_response_amplitude_attenuation.mat');
save(task3E_file, 'part4_task3E_data');
writetable(Task3EFrequencyResponseTable, fullfile(data_part4_path, 'part4_task3E_frequency_response_table.csv'));
writetable(Task3EAttenuationSummaryTable, fullfile(data_part4_path, 'part4_task3E_attenuation_summary_table.csv'));

fprintf('\nTask 3E data saved\n%s\n', task3E_file);

%% 21. Final combined data storage

part4_data = struct();
part4_data.project_name = 'REPORT 2 - PART IV';
part4_data.author = 'Giulio La Sala';
part4_data.description = 'Quarter-car coupling, 8-state PD/LQR control, and loaded/unloaded response analysis';
part4_data.date_created = datestr(now, 'yyyy-mm-dd HH:MM:SS');
part4_data.paths.script_path = script_path;
part4_data.paths.root_path = root_path;
part4_data.paths.data_part4_path = data_part4_path;
part4_data.paths.figure_path = figure_path;
part4_data.paths.task1_2_file = task_file;
part4_data.paths.task3A_file = task3A_file;
part4_data.paths.task3B_file = task3B_file;
part4_data.paths.task3C_file = task3C_file;
part4_data.paths.task3D_file = task3D_file;
part4_data.paths.task3E_file = task3E_file;
part4_data.task1_2 = part4_tasks1_2_data;
part4_data.task3A = part4_task3A_data;
part4_data.task3B = part4_task3B_data;
part4_data.task3C = part4_task3C_data;
part4_data.task3D = part4_task3D_data;
part4_data.task3E = part4_task3E_data;

part4_file = fullfile(data_part4_path, 'part4_complete_results.mat');
save(part4_file, 'part4_data');

fprintf('\nPart IV complete data saved\n%s\n', part4_file);

%% Local functions

function T = eigen_table(lambda)

    lambda = lambda(:);
    [~, idx] = sortrows([real(lambda), abs(imag(lambda))], [1 2]);
    lambda = lambda(idx);

    EigenvalueIndex = (1:numel(lambda)).';
    Real_lambda_rad_s = real(lambda);
    Imag_lambda_rad_s = imag(lambda);
    Frequency_Hz = abs(Imag_lambda_rad_s)/(2*pi);

    Abs_lambda = abs(lambda);
    Damping_ratio = NaN(size(lambda));
    idx_nonzero = Abs_lambda > 0;
    Damping_ratio(idx_nonzero) = ...
        -Real_lambda_rad_s(idx_nonzero)./Abs_lambda(idx_nonzero);

    T = table( ...
        EigenvalueIndex, ...
        Real_lambda_rad_s, ...
        Imag_lambda_rad_s, ...
        Frequency_Hz, ...
        Damping_ratio, ...
        'VariableNames', { ...
            'EigenvalueIndex', ...
            'Real_lambda_rad_s', ...
            'Imag_lambda_rad_s', ...
            'Frequency_Hz', ...
            'Damping_ratio'});

end

function zeta = damping_ratio_from_lambda(lambda)

    if abs(lambda) > 0
        zeta = -real(lambda)/abs(lambda);
    else
        zeta = NaN;
    end

end

function Mode = dominant_pd_mode(lambda, omega_v)

    lambda = lambda(:);
    tol_imag = 1e-6;

    idx_osc = abs(imag(lambda)) > tol_imag;
    lambda_osc = lambda(idx_osc);

    if isempty(lambda_osc)
        [~, idx_dom] = max(real(lambda));
        lambda_sel = lambda(idx_dom);
        Mode.lambda = lambda_sel;
        Mode.sigma = real(lambda_sel);
        Mode.freq_Hz = NaN;
        Mode.zeta = damping_ratio_from_lambda(lambda_sel);
        return;
    end

    idx_not_valve = abs(imag(lambda_osc)) < 0.75*omega_v;
    lambda_candidate = lambda_osc(idx_not_valve);

    if isempty(lambda_candidate)
        lambda_candidate = lambda_osc;
    end

    freq_candidate = abs(imag(lambda_candidate))/(2*pi);
    [~, idx_low] = min(freq_candidate);
    lambda_sel = lambda_candidate(idx_low);

    Mode.lambda = lambda_sel;
    Mode.sigma = real(lambda_sel);
    Mode.freq_Hz = abs(imag(lambda_sel))/(2*pi);
    Mode.zeta = damping_ratio_from_lambda(lambda_sel);

end

function ModeTable = classify_8state_modes(lambda, omega_v, f_qc_Hz)

    lambda = lambda(:);
    tol_imag = 1e-6;

    ModeLabel = strings(numel(lambda),1);
    Frequency_Hz = abs(imag(lambda))/(2*pi);
    Real_lambda_rad_s = real(lambda);
    Imag_lambda_rad_s = imag(lambda);

    for k = 1:numel(lambda)

        f_k = Frequency_Hz(k);

        if abs(imag(lambda(k))) <= tol_imag

            ModeLabel(k) = "Real decay / non-oscillatory mode";

        elseif abs(imag(lambda(k))) > 0.75*omega_v

            ModeLabel(k) = "Servovalve high-frequency mode";

        elseif ~isempty(f_qc_Hz) && ...
                min(abs(f_k - f_qc_Hz)) < 0.30*max(min(f_qc_Hz), 1e-6)

            [~, idx_qc] = min(abs(f_k - f_qc_Hz));

            if idx_qc == 1
                ModeLabel(k) = "Vehicle ride-mode-related mode";
            elseif idx_qc == 2
                ModeLabel(k) = "Vehicle wheel-hop-related mode";
            else
                ModeLabel(k) = "Vehicle-related mode";
            end

        else

            ModeLabel(k) = "Hydraulic / actuator-payload coupled mode";

        end
    end

    Damping_ratio = NaN(numel(lambda),1);

    for k = 1:numel(lambda)
        Damping_ratio(k) = damping_ratio_from_lambda(lambda(k));
    end

    ModeTable = table( ...
        ModeLabel, ...
        Real_lambda_rad_s, ...
        Imag_lambda_rad_s, ...
        Frequency_Hz, ...
        Damping_ratio, ...
        'VariableNames', { ...
            'ModeLabel', ...
            'Real_lambda_rad_s', ...
            'Imag_lambda_rad_s', ...
            'Frequency_Hz', ...
            'Damping_ratio'});

    ModeTable = sortrows(ModeTable, ...
        {'Frequency_Hz','Real_lambda_rad_s'}, ...
        {'ascend','ascend'});

end

function SummaryTable = compact_modal_summary(case_name, lambda, omega_v, f_qc_Hz)

    lambda = lambda(:);

    stable = all(real(lambda) < 0);
    max_real = max(real(lambda));

    idx_osc = abs(imag(lambda)) > 1e-6;
    lambda_osc = lambda(idx_osc);

    lowest_freq = NaN;
    lowest_zeta = NaN;
    vehicle_ride_freq = NaN;
    vehicle_wheel_freq = NaN;
    valve_freq = NaN;

    if ~isempty(lambda_osc)

        freq_osc = abs(imag(lambda_osc))/(2*pi);

        [~, idx_low] = min(freq_osc);
        lam_low = lambda_osc(idx_low);
        lowest_freq = abs(imag(lam_low))/(2*pi);
        lowest_zeta = damping_ratio_from_lambda(lam_low);

        [~, idx_high] = max(freq_osc);
        lam_high = lambda_osc(idx_high);
        valve_freq = abs(imag(lam_high))/(2*pi);

        if numel(f_qc_Hz) >= 1
            [~, idx_ride] = min(abs(freq_osc - f_qc_Hz(1)));
            vehicle_ride_freq = freq_osc(idx_ride);
        end

        if numel(f_qc_Hz) >= 2
            [~, idx_wheel] = min(abs(freq_osc - f_qc_Hz(2)));
            vehicle_wheel_freq = freq_osc(idx_wheel);
        end

    end

    Case = string(case_name);
    Stable = stable;
    Max_real_lambda_rad_s = max_real;
    Lowest_osc_frequency_Hz = lowest_freq;
    Lowest_osc_damping_ratio = lowest_zeta;
    Ride_related_frequency_Hz = vehicle_ride_freq;
    Hydraulic_coupled_frequency_Hz = vehicle_wheel_freq;
    Highest_osc_frequency_Hz = valve_freq;

    SummaryTable = table( ...
        Case, ...
        Stable, ...
        Max_real_lambda_rad_s, ...
        Lowest_osc_frequency_Hz, ...
        Lowest_osc_damping_ratio, ...
        Ride_related_frequency_Hz, ...
        Hydraulic_coupled_frequency_Hz, ...
        Highest_osc_frequency_Hz, ...
        'VariableNames', { ...
            'Case', ...
            'Stable', ...
            'Max_real_lambda_rad_s', ...
            'Lowest_osc_frequency_Hz', ...
            'Lowest_osc_damping_ratio', ...
            'Ride_related_frequency_Hz', ...
            'Hydraulic_coupled_frequency_Hz', ...
            'Highest_osc_frequency_Hz'});

end

function EigenTable = build_full_eigen_table(ControllerLabel, LambdaCell)

    FullEigenSummary = [];

    for ic = 1:numel(ControllerLabel)

        lambda_i = LambdaCell{ic};

        for k = 1:numel(lambda_i)

            lam = lambda_i(k);

            FullEigenSummary = [FullEigenSummary; ...
                ic, ...
                k, ...
                real(lam), ...
                imag(lam), ...
                abs(imag(lam))/(2*pi), ...
                damping_ratio_from_lambda(lam)];

        end
    end

    EigenTable = array2table(FullEigenSummary, ...
        'VariableNames', { ...
            'ControllerIndex', ...
            'EigenvalueIndex', ...
            'Real_lambda_rad_s', ...
            'Imag_lambda_rad_s', ...
            'Frequency_Hz', ...
            'Damping_ratio'});

    EigenTable.Controller = ControllerLabel(EigenTable.ControllerIndex);
    EigenTable = movevars(EigenTable, 'Controller', 'Before', 'ControllerIndex');

end

function M = task3B_hydraulic_metrics(X, u, idx_ss, P10_original, P20_original)

    dp1 = X(:,1);
    dp2 = X(:,2);
    xp  = X(:,3);
    vp  = X(:,4);
    xv  = X(:,5);
    vv  = X(:,6);

    p1 = P10_original + dp1;
    p2 = P20_original + dp2;

    M = struct();

    M.dp1_amp_ss_bar = 0.5*(max(dp1(idx_ss)) - min(dp1(idx_ss)))/1e5;
    M.dp2_amp_ss_bar = 0.5*(max(dp2(idx_ss)) - min(dp2(idx_ss)))/1e5;
    M.max_abs_dp1_bar = max(abs(dp1))/1e5;
    M.max_abs_dp2_bar = max(abs(dp2))/1e5;
    M.p1_min_bar = min(p1)/1e5;
    M.p1_max_bar = max(p1)/1e5;
    M.p2_min_bar = min(p2)/1e5;
    M.p2_max_bar = max(p2)/1e5;
    M.xp_amp_ss_mm = 0.5*(max(xp(idx_ss)) - min(xp(idx_ss)))*1e3;
    M.max_abs_xp_mm = max(abs(xp))*1e3;
    M.max_abs_vp_mm_s = max(abs(vp))*1e3;
    M.max_abs_xv_mm = max(abs(xv))*1e3;
    M.max_abs_vv_mm_s = max(abs(vv))*1e3;
    M.max_abs_u_V = max(abs(u));
    M.voltage_within_limit = M.max_abs_u_V <= 10;

end

function disable_interactivity(fig_handle)

    ax_all = findall(fig_handle, 'Type', 'axes');

    for ia = 1:numel(ax_all)
        try
            disableDefaultInteractivity(ax_all(ia));
        catch
        end
    end

end
