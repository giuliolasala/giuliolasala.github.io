%% REPORT 2 - PART III
% PD and Full-State Feedback Control of the Servo-Hydraulic Cylinder
%
% Author: Giulio La Sala
%
% The script loads the selected linearized servo-hydraulic actuator model 
% from Part II(b), studies piston-displacement PD feedback, 
% designs two full-state LQR controllers, and tests the controlled actuator
% response to sinusoidal servovalve input signals.
%
% Selected system from Part II(b), Task 4A:
%     p_s      = 210 bar
%     Cylinder = Rexroth CGH1 125/70
%     Valve    = 79-2XXX Standard - 10%
%
% Linearized state vector:
%     X = [Dp1; Dp2; Dxp; Dvp; Dxv; Dvv]
%
% Task 1 feedback law:
%     u(t) = u_ref(t) - G_P*Dxp(t) - G_D*Dvp(t)
%
% Task 1 gain vector:
%     G_PD = [0 0 G_P G_D 0 0]
%
% Task 1 closed-loop matrix:
%     A_cl = A_lin - B_lin*G_PD
%
% Task 1 PD selection convention:
%     According to the accepted controller-design convention for this task,
%     G_P and G_D are allowed to be either positive or negative. Therefore,
%     the final PD candidate is selected from the full tested interval based
%     on closed-loop stability, modal improvement, and representative
%     voltage demand.
%
% Task 2 full-state feedback law:
%     u(t) = Gref*r(t) - G*X(t)
%
% Task 3 reference/input signal:
%     u_ref(t) = u_amp*sin(2*pi*f*t)
%
% For the open-loop case, u_ref(t) is directly applied to the servovalve.
% For the feedback controllers, the actual command is:
%
%     u(t) = u_ref(t) - G*X(t)
%
% Main outputs:
%     1. PD eigenvalue-sweep tables and figures
%     2. Selected PD controller data
%     3. Full-state LQR gain tables and eigenvalue figures
%     4. Low-frequency tracking results
%     5. Sinusoidal servovalve-input response metrics
%     6. Vector PDF figures
%     7. MAT-files and CSV tables for all tasks

clear; clc; close all;

%% 1. Project paths

script_path = fileparts(mfilename('fullpath'));
root_path   = fileparts(script_path);

data_part2b_path = fullfile(root_path, 'DATAS', 'PART 2B');
data_part3_path  = fullfile(root_path, 'DATAS', 'PART 3');
figure_path      = fullfile(root_path, 'FIGURES', 'PART 3');

if ~exist(data_part3_path, 'dir')
    mkdir(data_part3_path);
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

%% 3. Load selected linearized system from Part II(b)

part2b_task4A_file = fullfile(data_part2b_path, ...
    'part2b_task4A_linearized_step_response.mat');

if ~isfile(part2b_task4A_file)
    error('Part II(b) Task 4A file not found:\n%s', part2b_task4A_file);
end

load(part2b_task4A_file, 'task4A_linearized_data');

A_lin = task4A_linearized_data.A_lin;
B_lin = task4A_linearized_data.B_lin;
par   = task4A_linearized_data.par;

ps_bar     = task4A_linearized_data.ps_bar;
ps_Pa      = task4A_linearized_data.ps_Pa;
cyl_name   = string(task4A_linearized_data.cylinder);
valve_name = string(task4A_linearized_data.valve);

A1  = task4A_linearized_data.A1;
A2  = task4A_linearized_data.A2;
V10 = task4A_linearized_data.V10;
V20 = task4A_linearized_data.V20;

P10 = task4A_linearized_data.P10;
P20 = task4A_linearized_data.P20;

Kq1 = task4A_linearized_data.Kq1;
Kq2 = task4A_linearized_data.Kq2;
Kc1 = task4A_linearized_data.Kc1;
Kc2 = task4A_linearized_data.Kc2;

u_max = 10;

fprintf('\nREPORT 2 - PART III\n');
fprintf('PD and full-state feedback control of the servo-hydraulic cylinder\n');

fprintf('\nSelected system from Part II(b)\n');
fprintf('Supply pressure: %.1f bar\n', ps_bar);
fprintf('Cylinder: %s\n', cyl_name);
fprintf('Valve: %s\n', valve_name);
fprintf('A1 = %.6e m^2\n', A1);
fprintf('A2 = %.6e m^2\n', A2);
fprintf('V10 = %.6e m^3\n', V10);
fprintf('V20 = %.6e m^3\n', V20);
fprintf('P10 = %.6f bar\n', P10/1e5);
fprintf('P20 = %.6f bar\n', P20/1e5);
fprintf('omega_v = %.6f rad/s\n', par.omega_v);
fprintf('zeta    = %.6f\n', par.zeta);
fprintf('k_v     = %.6e m/V\n', par.k_v);

%% 4. Task 1 open-loop eigenvalue analysis

lambda_open = eig(A_lin);
ModeOpen = classify_modes(lambda_open, par.omega_v);

fprintf('\nTask 1 open-loop eigenvalues\n');

for k = 1:numel(lambda_open)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
        k, real(lambda_open(k)), imag(lambda_open(k)));
end

if all(real(lambda_open) < 0)
    fprintf('Open-loop stability check: stable.\n');
else
    fprintf('WARNING: open-loop system has at least one unstable pole.\n');
end

fprintf('\nOpen-loop modal classification\n');
print_mode_classification(ModeOpen);

%% 5. Task 1 PD gain parameterization

voltage_fraction = 0.80;

Dxp_ref_gain = 5e-3;
Dvp_ref_gain = 50e-3;

GP_scale = voltage_fraction*u_max / Dxp_ref_gain;
GD_scale = voltage_fraction*u_max / Dvp_ref_gain;

fprintf('\nTask 1 PD gain scaling\n');
fprintf('Reference displacement perturbation = %.3f mm\n', Dxp_ref_gain*1e3);
fprintf('Reference velocity perturbation     = %.3f mm/s\n', Dvp_ref_gain*1e3);
fprintf('Voltage fraction used for scaling   = %.2f\n', voltage_fraction);
fprintf('G_P scale = %.6e V/m\n', GP_scale);
fprintf('G_D scale = %.6e V/(m/s)\n', GD_scale);

%% 6. Task 1 gain-sweep definitions

N_gain = 121;
gain_index = linspace(-1.5, 1.5, N_gain);

Sweep = struct([]);

Sweep(1).name   = 'P-only';
Sweep(1).GP_vec = gain_index * GP_scale;
Sweep(1).GD_vec = zeros(size(gain_index));

Sweep(2).name   = 'D-only';
Sweep(2).GP_vec = zeros(size(gain_index));
Sweep(2).GD_vec = gain_index * GD_scale;

Sweep(3).name   = 'PD-combined';
Sweep(3).GP_vec = gain_index * GP_scale;
Sweep(3).GD_vec = gain_index * GD_scale;

nSweep = numel(Sweep);

%% 7. Task 1 run gain sweeps

AllResults = [];

for is = 1:nSweep

    fprintf('\nGain sweep: %s\n', Sweep(is).name);

    Sweep(is).lambda_all = cell(N_gain,1);
    Sweep(is).lambda_hyd = cell(N_gain,1);
    Sweep(is).lambda_real = cell(N_gain,1);
    Sweep(is).lambda_valve = cell(N_gain,1);

    Sweep(is).stable = false(N_gain,1);
    Sweep(is).physically_admissible = false(N_gain,1);

    Sweep(is).max_real = NaN(N_gain,1);
    Sweep(is).hyd_sigma = NaN(N_gain,1);
    Sweep(is).hyd_omega = NaN(N_gain,1);
    Sweep(is).hyd_freq_Hz = NaN(N_gain,1);
    Sweep(is).hyd_zeta = NaN(N_gain,1);
    Sweep(is).u_est = NaN(N_gain,1);
    Sweep(is).score = NaN(N_gain,1);

    for i = 1:N_gain

        GP = Sweep(is).GP_vec(i);
        GD = Sweep(is).GD_vec(i);

        G_PD = [0 0 GP GD 0 0];

        A_cl = A_lin - B_lin*G_PD;
        lambda_cl = eig(A_cl);
        ModeCL = classify_modes(lambda_cl, par.omega_v);

        Sweep(is).lambda_all{i} = lambda_cl;
        Sweep(is).lambda_hyd{i} = ModeCL.lambda_hyd;
        Sweep(is).lambda_real{i} = ModeCL.lambda_real;
        Sweep(is).lambda_valve{i} = ModeCL.lambda_valve;

        Sweep(is).stable(i) = all(real(lambda_cl) < 0);
        Sweep(is).max_real(i) = max(real(lambda_cl));

        Sweep(is).hyd_sigma(i) = ModeCL.hyd_sigma;
        Sweep(is).hyd_omega(i) = ModeCL.hyd_omega;
        Sweep(is).hyd_freq_Hz(i) = ModeCL.hyd_freq_Hz;
        Sweep(is).hyd_zeta(i) = ModeCL.hyd_zeta;

        Sweep(is).u_est(i) = abs(GP)*Dxp_ref_gain + abs(GD)*Dvp_ref_gain;

        Sweep(is).physically_admissible(i) = Sweep(is).u_est(i) <= u_max;

        if Sweep(is).stable(i) && Sweep(is).physically_admissible(i)

            sigma_improvement = ModeOpen.hyd_sigma - ModeCL.hyd_sigma;
            zeta_improvement  = ModeCL.hyd_zeta - ModeOpen.hyd_zeta;
            freq_ratio        = ModeCL.hyd_freq_Hz / ModeOpen.hyd_freq_Hz;
            freq_penalty      = abs(freq_ratio - 1);

            Sweep(is).score(i) = ...
                sigma_improvement + ...
                20*zeta_improvement - ...
                5*freq_penalty;

        else

            Sweep(is).score(i) = -Inf;

        end

        AllResults = [AllResults; ...
            is, ...
            i, ...
            gain_index(i), ...
            GP, ...
            GD, ...
            Sweep(is).stable(i), ...
            Sweep(is).physically_admissible(i), ...
            Sweep(is).max_real(i), ...
            Sweep(is).hyd_sigma(i), ...
            Sweep(is).hyd_omega(i), ...
            Sweep(is).hyd_freq_Hz(i), ...
            Sweep(is).hyd_zeta(i), ...
            Sweep(is).u_est(i), ...
            Sweep(is).score(i)];

    end
end

SweepTable = array2table(AllResults, ...
    'VariableNames', { ...
        'SweepIndex', ...
        'GainIndexNumber', ...
        'GainIndex', ...
        'GP_V_per_m', ...
        'GD_V_per_m_s', ...
        'Stable', ...
        'Physically_admissible', ...
        'Max_real_lambda_rad_s', ...
        'Hydraulic_sigma_rad_s', ...
        'Hydraulic_omega_rad_s', ...
        'Hydraulic_frequency_Hz', ...
        'Hydraulic_zeta', ...
        'Estimated_voltage_V', ...
        'Score'});

disp(' ');
disp('Task 1 gain-sweep summary');
disp(SweepTable);

%% 8. Task 1 selected PD candidate

valid_pd_idx = ...
    SweepTable.Stable == true & ...
    SweepTable.Physically_admissible == true & ...
    isfinite(SweepTable.Score);

if ~any(valid_pd_idx)

    warning(['No stable voltage-limited PD gain was found. ', ...
        'Selecting open-loop equivalent gains.']);

    selected_sweep_idx = 1;
    selected_gain_idx = find(abs(gain_index) == min(abs(gain_index)), 1, 'first');
    best_score = -Inf;

else

    CandidateScores = SweepTable.Score;
    CandidateScores(~valid_pd_idx) = -Inf;

    [best_score, idx_best_global] = max(CandidateScores);

    selected_sweep_idx = SweepTable.SweepIndex(idx_best_global);
    selected_gain_idx = SweepTable.GainIndexNumber(idx_best_global);

end

GP_selected = Sweep(selected_sweep_idx).GP_vec(selected_gain_idx);
GD_selected = Sweep(selected_sweep_idx).GD_vec(selected_gain_idx);

G_selected = [0 0 GP_selected GD_selected 0 0];
A_selected = A_lin - B_lin*G_selected;
lambda_selected = eig(A_selected);
ModeSelected = classify_modes(lambda_selected, par.omega_v);

PD_is_effective = abs(GP_selected) > 0 || abs(GD_selected) > 0;

fprintf('\nSelected PD candidate\n');
fprintf('Sweep type: %s\n', Sweep(selected_sweep_idx).name);
fprintf('Gain index: %.6f\n', gain_index(selected_gain_idx));
fprintf('G_P = %.6e V/m\n', GP_selected);
fprintf('G_D = %.6e V/(m/s)\n', GD_selected);
fprintf('G_P and G_D sign convention: unrestricted by sign.\n');
fprintf('Candidate score = %.6e\n', best_score);
fprintf('Estimated voltage = %.6f V\n', ...
    abs(GP_selected)*Dxp_ref_gain + abs(GD_selected)*Dvp_ref_gain);

if ~PD_is_effective
    fprintf('Selected admissible PD is equivalent to the open-loop system.\n');
end

fprintf('\nSelected closed-loop eigenvalues\n');
for k = 1:numel(lambda_selected)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
        k, real(lambda_selected(k)), imag(lambda_selected(k)));
end

fprintf('\nSelected hydraulic mode properties\n');
fprintf('sigma_hyd = %.6f rad/s\n', ModeSelected.hyd_sigma);
fprintf('omega_hyd = %.6f rad/s\n', ModeSelected.hyd_omega);
fprintf('f_hyd     = %.6f Hz\n', ModeSelected.hyd_freq_Hz);
fprintf('zeta_hyd  = %.6f\n', ModeSelected.hyd_zeta);

%% 9. Task 1 selected-controller table

if PD_is_effective
    selected_pd_label = 'Selected PD';
else
    selected_pd_label = 'Selected admissible PD open-loop equivalent';
end

CandidateName = {
    'Open-loop';
    selected_pd_label
};

CandidateGP = [0; GP_selected];
CandidateGD = [0; GD_selected];

CandidateStable = [
    all(real(lambda_open) < 0);
    all(real(lambda_selected) < 0)
];

CandidateVoltageEst = [
    0;
    abs(GP_selected)*Dxp_ref_gain + abs(GD_selected)*Dvp_ref_gain
];

CandidatePhysicallyAdmissible = [
    true;
    CandidateVoltageEst(2) <= u_max
];

CandidateMaxReal = [
    max(real(lambda_open));
    max(real(lambda_selected))
];

CandidateHydSigma = [
    ModeOpen.hyd_sigma;
    ModeSelected.hyd_sigma
];

CandidateHydFreqHz = [
    ModeOpen.hyd_freq_Hz;
    ModeSelected.hyd_freq_Hz
];

CandidateHydZeta = [
    ModeOpen.hyd_zeta;
    ModeSelected.hyd_zeta
];

CandidateTable = table( ...
    CandidateName(:), ...
    CandidateGP(:), ...
    CandidateGD(:), ...
    CandidateStable(:), ...
    CandidatePhysicallyAdmissible(:), ...
    CandidateMaxReal(:), ...
    CandidateHydSigma(:), ...
    CandidateHydFreqHz(:), ...
    CandidateHydZeta(:), ...
    CandidateVoltageEst(:), ...
    'VariableNames', { ...
        'Case', ...
        'GP_V_per_m', ...
        'GD_V_per_m_s', ...
        'Stable', ...
        'Physically_admissible', ...
        'Max_real_lambda_rad_s', ...
        'Hydraulic_sigma_rad_s', ...
        'Hydraulic_frequency_Hz', ...
        'Hydraulic_zeta', ...
        'Estimated_voltage_V'});

disp(' ');
disp('Task 1 selected-controller table');
disp(CandidateTable);

%% 10. Task 1 Plot - hydraulic-mode eigenvalue migration

fig_hyd = figure('Color','w');
tiledlayout(1,nSweep,'TileSpacing','compact','Padding','compact');

for is = 1:nSweep

    nexttile;
    hold on;
    box on;

    real_points = [];
    imag_points = [];
    color_points = [];

    for i = 1:N_gain

        lambda_h = Sweep(is).lambda_hyd{i};

        real_points = [real_points; real(lambda_h(:))];
        imag_points = [imag_points; imag(lambda_h(:))];
        color_points = [color_points; gain_index(i)*ones(numel(lambda_h),1)];

    end

    scatter(real_points, imag_points, 22, color_points, 'filled');

    plot(real(ModeOpen.lambda_hyd), imag(ModeOpen.lambda_hyd), ...
        'ko', ...
        'MarkerSize', 8, ...
        'LineWidth', 1.8, ...
        'DisplayName','Open-loop');

    if is == selected_sweep_idx
        plot(real(ModeSelected.lambda_hyd), imag(ModeSelected.lambda_hyd), ...
            'kp', ...
            'MarkerSize', 12, ...
            'LineWidth', 2.0, ...
            'DisplayName','Selected PD');
    end

    xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
    yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

    xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
    ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
    title(Sweep(is).name, 'Interpreter','none');

    cb = colorbar;
    cb.Label.String = 'Gain index';
    cb.FontName = 'Courier New';

end

sgtitle(sprintf('Hydraulic-mode eigenvalue migration | p_s = %d bar | %s | %s', ...
    ps_bar, cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_hyd = fullfile(figure_path, ...
    'fig_3_01_task1_hydraulic_mode_migration.pdf');

exportgraphics(fig_hyd, file_hyd, 'ContentType','vector');

%% 11. Task 1 Plot - dominant real pole versus gain index

fig_dom = figure('Color','w');
tl_dom = tiledlayout(1,nSweep,'TileSpacing','compact','Padding','compact');

for is = 1:nSweep

    nexttile;
    hold on;
    box on;

    stable_idx = Sweep(is).stable;
    unstable_idx = ~Sweep(is).stable;

    plot(gain_index(stable_idx), Sweep(is).max_real(stable_idx), ...
        'b-', ...
        'LineWidth', 1.6, ...
        'HandleVisibility','off');

    plot(gain_index(stable_idx), Sweep(is).max_real(stable_idx), ...
        'bo', ...
        'MarkerSize', 4, ...
        'LineWidth', 1.0, ...
        'HandleVisibility','off');

    plot(gain_index(unstable_idx), Sweep(is).max_real(unstable_idx), ...
        'rx', ...
        'MarkerSize', 5, ...
        'LineWidth', 1.1, ...
        'HandleVisibility','off');

    yline(max(real(lambda_open)), ...
        'k--', ...
        'LineWidth', 1.2, ...
        'HandleVisibility','off');

    yline(0, ...
        'r:', ...
        'LineWidth', 1.2, ...
        'HandleVisibility','off');

    if is == selected_sweep_idx
        plot(gain_index(selected_gain_idx), ...
            Sweep(is).max_real(selected_gain_idx), ...
            'kp', ...
            'MarkerSize', 12, ...
            'LineWidth', 2.0, ...
            'HandleVisibility','off');
    end

    xlabel('Gain index [-]', 'Interpreter','tex');
    ylabel('max Real(\lambda) [rad/s]', 'Interpreter','tex');
    title(Sweep(is).name, 'Interpreter','none');

end

tl_dom.Position(2) = 0.17;
tl_dom.Position(4) = 0.72;

add_overlay_legend(fig_dom, { ...
    {'b-',  'stable'}; ...
    {'rx',  'unstable'}; ...
    {'k--', 'open-loop reference'}; ...
    {'r:',  'stability limit'}; ...
    {'kp',  'selected PD'}}, 5);

sgtitle(sprintf('Dominant real pole | p_s = %d bar | %s | %s', ...
    ps_bar, cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_dom = fullfile(figure_path, ...
    'fig_3_02_task1_dominant_real_pole_vs_gain_index.pdf');

exportgraphics(fig_dom, file_dom, 'ContentType','vector');

%% 12. Task 1 Plot - open-loop versus selected PD eigenvalues

fig_compare = figure('Color','w');
hold on;
box on;

lambda_open_reduced = [ModeOpen.lambda_hyd(:); ModeOpen.lambda_real(:)];
lambda_sel_reduced  = [ModeSelected.lambda_hyd(:); ModeSelected.lambda_real(:)];

lambda_open_sorted = sort_reduced_modes(lambda_open_reduced);
lambda_sel_sorted  = sort_reduced_modes(lambda_sel_reduced);

n_modes = min(numel(lambda_open_sorted), numel(lambda_sel_sorted));

for k = 1:n_modes
    plot([real(lambda_open_sorted(k)) real(lambda_sel_sorted(k))], ...
         [imag(lambda_open_sorted(k)) imag(lambda_sel_sorted(k))], ...
         'k--', ...
         'LineWidth', 1.0, ...
         'HandleVisibility','off');
end

plot(real(lambda_open_sorted), imag(lambda_open_sorted), ...
    'ko', ...
    'MarkerSize', 8, ...
    'LineWidth', 1.8, ...
    'DisplayName','Open-loop');

plot(real(lambda_sel_sorted), imag(lambda_sel_sorted), ...
    'rx', ...
    'MarkerSize', 9, ...
    'LineWidth', 2.0, ...
    'DisplayName','Selected PD');

xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
title(sprintf('Open-loop vs selected PD eigenvalues | %s | %s', ...
    cyl_name, valve_name), ...
    'Interpreter','none');

legend('Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',2, ...
    'Interpreter','tex');

file_compare = fullfile(figure_path, ...
    'fig_3_03_task1_open_loop_vs_selected_PD_eigenvalues.pdf');

exportgraphics(fig_compare, file_compare, 'ContentType','vector');

%% 13. Task 1 table export and data storage

sweep_table_file = fullfile(data_part3_path, 'part3_task1_gain_sweep_table.csv');
candidate_table_file = fullfile(data_part3_path, 'part3_task1_selected_candidate_table.csv');

writetable(SweepTable, sweep_table_file);
writetable(CandidateTable, candidate_table_file);

part3_task1_data = struct();
part3_task1_data.project_name = 'REPORT 2 - PART III';
part3_task1_data.author = 'Giulio La Sala';
part3_task1_data.description = 'Part III Task 1 - PD feedback using piston displacement and velocity';
part3_task1_data.source_file = part2b_task4A_file;
part3_task1_data.ps_bar = ps_bar;
part3_task1_data.ps_Pa = ps_Pa;
part3_task1_data.cylinder = cyl_name;
part3_task1_data.valve = valve_name;
part3_task1_data.A_lin = A_lin;
part3_task1_data.B_lin = B_lin;
part3_task1_data.par = par;
part3_task1_data.lambda_open = lambda_open;
part3_task1_data.ModeOpen = ModeOpen;
part3_task1_data.voltage_fraction = voltage_fraction;
part3_task1_data.Dxp_ref_gain = Dxp_ref_gain;
part3_task1_data.Dvp_ref_gain = Dvp_ref_gain;
part3_task1_data.GP_scale = GP_scale;
part3_task1_data.GD_scale = GD_scale;
part3_task1_data.gain_index = gain_index;
part3_task1_data.Sweep = Sweep;
part3_task1_data.SweepTable = SweepTable;
part3_task1_data.CandidateTable = CandidateTable;
part3_task1_data.selection_rule = 'Stable and voltage-limited PD candidate selected with unrestricted GP and GD signs';
part3_task1_data.selected.sweep_index = selected_sweep_idx;
part3_task1_data.selected.sweep_name = Sweep(selected_sweep_idx).name;
part3_task1_data.selected.gain_index_number = selected_gain_idx;
part3_task1_data.selected.gain_index = gain_index(selected_gain_idx);
part3_task1_data.selected.GP = GP_selected;
part3_task1_data.selected.GD = GD_selected;
part3_task1_data.selected.G = G_selected;
part3_task1_data.selected.A_cl = A_selected;
part3_task1_data.selected.lambda = lambda_selected;
part3_task1_data.selected.Mode = ModeSelected;
part3_task1_data.selected.is_effective = PD_is_effective;
part3_task1_data.selected.physically_admissible = ...
    abs(GP_selected)*Dxp_ref_gain + abs(GD_selected)*Dvp_ref_gain <= u_max;
part3_task1_data.figures.hydraulic_migration = file_hyd;
part3_task1_data.figures.dominant_real_pole = file_dom;
part3_task1_data.figures.eigen_compare = file_compare;
part3_task1_data.paths.sweep_table_csv = sweep_table_file;
part3_task1_data.paths.candidate_table_csv = candidate_table_file;

task1_file = fullfile(data_part3_path, ...
    'part3_task1_PD_feedback_eigenvalue_analysis.mat');

save(task1_file, 'part3_task1_data');

fprintf('\nTask 1 data saved\n%s\n', task1_file);

%% 14. Task 2 full-state feedback setup

fprintf('\nTask 2 full-state feedback control\n');

p_ref  = 2.0e6;
xp_ref = 5.0e-3;
vp_ref = 0.10;
xv_ref = 0.5e-3;
vv_ref = 0.50;

u_ref_scale = 5;

x_scale = [ ...
    p_ref; ...
    p_ref; ...
    xp_ref; ...
    vp_ref; ...
    xv_ref; ...
    vv_ref];

Q_base = diag(1./x_scale.^2);
R_base = 1/u_ref_scale^2;

fprintf('\nLQR normalization scales\n');
fprintf('p_ref        = %.3e Pa = %.3f bar\n', p_ref, p_ref/1e5);
fprintf('xp_ref       = %.3e m  = %.3f mm\n', xp_ref, xp_ref*1e3);
fprintf('vp_ref       = %.3e m/s = %.3f mm/s\n', vp_ref, vp_ref*1e3);
fprintf('xv_ref       = %.3e m  = %.3f mm\n', xv_ref, xv_ref*1e3);
fprintf('vv_ref       = %.3e m/s\n', vv_ref);
fprintf('u_ref_scale  = %.3f V\n', u_ref_scale);

%% 15. Task 2 controllability and stabilizability check

C_xp = [0 0 1 0 0 0];

Sx = diag(x_scale);
A_s = Sx \ A_lin * Sx;
B_s = Sx \ B_lin;
C_xp_s = C_xp * Sx;

n_states = size(A_lin,1);

Co_s = ctrb(A_s, B_s);
rank_Co = rank(Co_s);

lambda_A = eig(A_lin);

tol_rank = 1e-8;
tol_stab = 1e-8;

ModeControllable = false(numel(lambda_A),1);

for k = 1:numel(lambda_A)

    lambda_k = lambda_A(k);
    PBH_matrix = [lambda_k*eye(n_states) - A_s, B_s];
    ModeControllable(k) = rank(PBH_matrix, tol_rank) == n_states;

end

UncontrollableLambda = lambda_A(~ModeControllable);
UncontrollableStable = all(real(UncontrollableLambda) < -tol_stab);
SystemStabilizable = all(ModeControllable | real(lambda_A) < -tol_stab);

fprintf('\nFull-state controllability check\n');
fprintf('rank(ctrb(A_s,B_s)) = %d / %d\n', rank_Co, n_states);

if rank_Co < n_states
    fprintf('Full-state controllability: not fully controllable.\n');
    fprintf('LQR is acceptable if all uncontrollable modes are stable.\n');
else
    fprintf('Full-state controllability: fully controllable.\n');
end

fprintf('\nPBH stabilizability check\n');
for k = 1:numel(lambda_A)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s | controllable = %d\n', ...
        k, real(lambda_A(k)), imag(lambda_A(k)), ModeControllable(k));
end

fprintf('\nNumber of uncontrollable modes = %d\n', numel(UncontrollableLambda));

if SystemStabilizable
    fprintf('Stabilizability check: passed.\n');
else
    warning('Stabilizability check failed. At least one uncontrollable mode is unstable.');
end

%% 16. Task 2 LQR controller design

Q1 = Q_base;
R1 = 5*R_base;

G_lqr_1 = lqr(A_lin, B_lin, Q1, R1);
A_cl_1 = A_lin - B_lin*G_lqr_1;
lambda_cl_1 = eig(A_cl_1);
ModeLQR1 = classify_modes(lambda_cl_1, par.omega_v);

fprintf('\nController 1: conservative LQR\n');
fprintf('G1 = [');
fprintf(' %.6e', G_lqr_1);
fprintf(' ]\n');

for k = 1:numel(lambda_cl_1)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
        k, real(lambda_cl_1(k)), imag(lambda_cl_1(k)));
end

Q2 = Q_base;
Q2(3,3) = 20*Q2(3,3);
Q2(4,4) = 10*Q2(4,4);

R2 = 0.5*R_base;

G_lqr_2 = lqr(A_lin, B_lin, Q2, R2);
A_cl_2 = A_lin - B_lin*G_lqr_2;
lambda_cl_2 = eig(A_cl_2);
ModeLQR2 = classify_modes(lambda_cl_2, par.omega_v);

fprintf('\nController 2: aggressive LQR\n');
fprintf('G2 = [');
fprintf(' %.6e', G_lqr_2);
fprintf(' ]\n');

for k = 1:numel(lambda_cl_2)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
        k, real(lambda_cl_2(k)), imag(lambda_cl_2(k)));
end

%% 17. Task 2 reference gains

f_ref_Hz = 0.5;
omega_ref = 2*pi*f_ref_Hz;
I6 = eye(n_states);

A_cl_1_s = Sx \ A_cl_1 * Sx;
A_cl_2_s = Sx \ A_cl_2 * Sx;

H_dc_1 = C_xp_s*((-A_cl_1_s)\B_s);
H_dc_2 = C_xp_s*((-A_cl_2_s)\B_s);

H_low_1 = C_xp_s*((1i*omega_ref*I6 - A_cl_1_s)\B_s);
H_low_2 = C_xp_s*((1i*omega_ref*I6 - A_cl_2_s)\B_s);

Gref_dc_1 = 1/abs(H_dc_1);
Gref_dc_2 = 1/abs(H_dc_2);

Gref_1 = 1/abs(H_low_1);
Gref_2 = 1/abs(H_low_2);

phase_low_1_deg = angle(H_low_1)*180/pi;
phase_low_2_deg = angle(H_low_2)*180/pi;

fprintf('\nReference gains\n');
fprintf('Reference frequency f_ref = %.3f Hz\n', f_ref_Hz);
fprintf('Reference angular frequency omega_ref = %.6f rad/s\n', omega_ref);
fprintf('Controller 1 |H_0p5Hz| = %.6e m/V, Gref = %.6e V/m\n', abs(H_low_1), Gref_1);
fprintf('Controller 2 |H_0p5Hz| = %.6e m/V, Gref = %.6e V/m\n', abs(H_low_2), Gref_2);

%% 18. Task 2 tables

ControllerName = { ...
    'LQR conservative';
    'LQR aggressive'};

FullStateGainTable = table( ...
    ControllerName(:), ...
    [G_lqr_1(1); G_lqr_2(1)], ...
    [G_lqr_1(2); G_lqr_2(2)], ...
    [G_lqr_1(3); G_lqr_2(3)], ...
    [G_lqr_1(4); G_lqr_2(4)], ...
    [G_lqr_1(5); G_lqr_2(5)], ...
    [G_lqr_1(6); G_lqr_2(6)], ...
    [Gref_dc_1; Gref_dc_2], ...
    [Gref_1; Gref_2], ...
    [all(real(lambda_cl_1) < 0); all(real(lambda_cl_2) < 0)], ...
    [max(real(lambda_cl_1)); max(real(lambda_cl_2))], ...
    'VariableNames', { ...
        'Controller', ...
        'Gp1_V_per_Pa', ...
        'Gp2_V_per_Pa', ...
        'Gxp_V_per_m', ...
        'Gvp_V_per_m_s', ...
        'Gxv_V_per_m', ...
        'Gvv_V_per_m_s', ...
        'Gref_DC_V_per_m', ...
        'Gref_0p5Hz_V_per_m', ...
        'Stable', ...
        'Max_real_lambda_rad_s'});

disp(' ');
disp('Full-state feedback gain table');
disp(FullStateGainTable);

ControllerLabel = { ...
    'Open-loop';
    'LQR conservative';
    'LQR aggressive'};

LambdaCell = {lambda_open; lambda_cl_1; lambda_cl_2};
ModeCell = {ModeOpen; ModeLQR1; ModeLQR2};

FullStateEigenTable = build_eigen_table(ControllerLabel, LambdaCell);
FullStateModalTable = build_modal_table(ControllerLabel, LambdaCell, ModeCell);

disp(' ');
disp('Full-state modal summary');
disp(FullStateModalTable);

%% 19. Task 2 Plot - eigenvalue comparison

fig_fs_eig = figure('Color','w');
tl_fs_eig = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');

nexttile(1);
hold on;
box on;

plot(real(lambda_open), imag(lambda_open), ...
    'ko', ...
    'MarkerSize', 8, ...
    'LineWidth', 1.7, ...
    'HandleVisibility','off');

plot(real(lambda_selected), imag(lambda_selected), ...
    'ms', ...
    'MarkerSize', 8, ...
    'LineWidth', 1.7, ...
    'HandleVisibility','off');

plot(real(lambda_cl_1), imag(lambda_cl_1), ...
    'bx', ...
    'MarkerSize', 9, ...
    'LineWidth', 1.8, ...
    'HandleVisibility','off');

plot(real(lambda_cl_2), imag(lambda_cl_2), ...
    'r+', ...
    'MarkerSize', 9, ...
    'LineWidth', 1.8, ...
    'HandleVisibility','off');

xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
title('Full eigenvalue map', 'Interpreter','tex');

nexttile(2);
hold on;
box on;

lambda_open_zoom = [ModeOpen.lambda_hyd(:); ModeOpen.lambda_real(:)];
lambda_pd_zoom = [ModeSelected.lambda_hyd(:); ModeSelected.lambda_real(:)];
lambda_lqr1_zoom = [ModeLQR1.lambda_hyd(:); ModeLQR1.lambda_real(:)];
lambda_lqr2_zoom = [ModeLQR2.lambda_hyd(:); ModeLQR2.lambda_real(:)];

plot(real(lambda_open_zoom), imag(lambda_open_zoom), ...
    'ko', ...
    'MarkerSize', 8, ...
    'LineWidth', 1.7, ...
    'HandleVisibility','off');

plot(real(lambda_pd_zoom), imag(lambda_pd_zoom), ...
    'ms', ...
    'MarkerSize', 8, ...
    'LineWidth', 1.7, ...
    'HandleVisibility','off');

plot(real(lambda_lqr1_zoom), imag(lambda_lqr1_zoom), ...
    'bx', ...
    'MarkerSize', 9, ...
    'LineWidth', 1.8, ...
    'HandleVisibility','off');

plot(real(lambda_lqr2_zoom), imag(lambda_lqr2_zoom), ...
    'r+', ...
    'MarkerSize', 9, ...
    'LineWidth', 1.8, ...
    'HandleVisibility','off');

xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
title('Zoom on hydraulic and slow modes', 'Interpreter','tex');

tl_fs_eig.Position(2) = 0.16;
tl_fs_eig.Position(4) = 0.74;

add_overlay_legend(fig_fs_eig, { ...
    {'ko', 'Open-loop'}; ...
    {'ms', 'Selected PD'}; ...
    {'bx', 'LQR conservative'}; ...
    {'r+', 'LQR aggressive'}}, 4);

sgtitle(sprintf('Open-loop vs controlled poles'), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_fs_eig = fullfile(figure_path, ...
    'fig_3_04_task2_full_state_eigenvalues_with_zoom.pdf');

disable_interactivity(fig_fs_eig);
exportgraphics(fig_fs_eig, file_fs_eig, 'ContentType','vector');

%% 20. Task 2 low-frequency harmonic tracking test

r_amp = 1.0e-3;
t_final = 20;
tspan_track = [0 t_final];
X0_track = zeros(6,1);

r_fun = @(t) r_amp*sin(omega_ref*t);

opts_track = odeset( ...
    'RelTol', 1e-7, ...
    'AbsTol', 1e-9);

ode_lqr_1 = @(t,X) A_cl_1*X + B_lin*Gref_1*r_fun(t);
ode_lqr_2 = @(t,X) A_cl_2*X + B_lin*Gref_2*r_fun(t);

[t1, X1] = ode15s(ode_lqr_1, tspan_track, X0_track, opts_track);
[t2, X2] = ode15s(ode_lqr_2, tspan_track, X0_track, opts_track);

r1 = r_amp*sin(omega_ref*t1);
r2 = r_amp*sin(omega_ref*t2);

u1 = Gref_1*r1 - X1*G_lqr_1.';
u2 = Gref_2*r2 - X2*G_lqr_2.';

T_ref = 1/f_ref_Hz;
t_ss_start = t_final - 2*T_ref;

idx1_ss = t1 >= t_ss_start;
idx2_ss = t2 >= t_ss_start;

r1_amp_ss = 0.5*(max(r1(idx1_ss)) - min(r1(idx1_ss)));
x1_amp_ss = 0.5*(max(X1(idx1_ss,3)) - min(X1(idx1_ss,3)));

r2_amp_ss = 0.5*(max(r2(idx2_ss)) - min(r2(idx2_ss)));
x2_amp_ss = 0.5*(max(X2(idx2_ss,3)) - min(X2(idx2_ss,3)));

tracking_gain_1 = x1_amp_ss/r1_amp_ss;
tracking_gain_2 = x2_amp_ss/r2_amp_ss;

tracking_phase_1_deg = phase_low_1_deg;
tracking_phase_2_deg = phase_low_2_deg;

u1_abs_max = max(abs(u1));
u2_abs_max = max(abs(u2));

TrackingSummaryTable = table( ...
    ControllerName(:), ...
    [r1_amp_ss; r2_amp_ss]*1e3, ...
    [x1_amp_ss; x2_amp_ss]*1e3, ...
    [tracking_gain_1; tracking_gain_2], ...
    [tracking_phase_1_deg; tracking_phase_2_deg], ...
    [u1_abs_max; u2_abs_max], ...
    [u1_abs_max <= u_max; u2_abs_max <= u_max], ...
    'VariableNames', { ...
        'Controller', ...
        'Reference_amplitude_mm', ...
        'Dxp_steady_state_amplitude_mm', ...
        'Tracking_amplitude_ratio', ...
        'Tracking_phase_deg', ...
        'Max_abs_control_voltage_V', ...
        'Voltage_within_limit'});

disp(' ');
disp('Full-state tracking summary');
disp(TrackingSummaryTable);

TrackingStateMaxTable = build_tracking_state_max_table( ...
    ControllerName, X1, X2, u1, u2, idx1_ss, idx2_ss);

LQRTrackingDifferenceTable = build_lqr_difference_table( ...
    t1, X1, u1, t2, X2, u2, t_ss_start, t_final);

%% 21. Task 2 Plots - tracking

fig_fs_track = figure('Color','w');
tl_track = tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

tl_track.Position(2) = 0.16;
tl_track.Position(4) = 0.74;

nexttile(1);
hold on;
box on;

plot(t1, r1*1e3, 'k--', 'LineWidth', 1.3, 'HandleVisibility','off');
plot(t1, X1(:,3)*1e3, 'b-', 'LineWidth', 1.5, 'HandleVisibility','off');
plot(t2, X2(:,3)*1e3, 'r-', 'LineWidth', 1.5, 'HandleVisibility','off');

ylim([-1.5 1.5]);
xlabel('Time [s]');
ylabel('\Delta x_p [mm]', 'Interpreter','tex');
title('Piston displacement tracking', 'Interpreter','tex');

nexttile(2);
hold on;
box on;

plot(t1, X1(:,4)*1e3, 'b-', 'LineWidth', 1.5, 'HandleVisibility','off');
plot(t2, X2(:,4)*1e3, 'r-', 'LineWidth', 1.5, 'HandleVisibility','off');

xlabel('Time [s]');
ylabel('\Delta v_p [mm/s]', 'Interpreter','tex');
title('Piston velocity', 'Interpreter','tex');

nexttile(3);
hold on;
box on;

plot(t1, u1, 'b-', 'LineWidth', 1.5, 'HandleVisibility','off');
plot(t2, u2, 'r-', 'LineWidth', 1.5, 'HandleVisibility','off');
yline(u_max, 'k--', 'LineWidth', 1.0, 'HandleVisibility','off');
yline(-u_max, 'k--', 'LineWidth', 1.0, 'HandleVisibility','off');

xlabel('Time [s]');
ylabel('u(t) [V]', 'Interpreter','tex');
title('Required control voltage', 'Interpreter','tex');

add_overlay_legend(fig_fs_track, { ...
    {'k--', 'reference'}; ...
    {'b-',  'LQR conservative'}; ...
    {'r-',  'LQR aggressive'}}, 3);

sgtitle(sprintf('Feedback tracking at %.1f Hz | p_s = %d bar | %s | %s', ...
    f_ref_Hz, ps_bar, cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_fs_track = fullfile(figure_path, ...
    'fig_3_05_task2_full_state_tracking_0p5Hz.pdf');

disable_interactivity(fig_fs_track);
exportgraphics(fig_fs_track, file_fs_track, 'ContentType','vector');

fig_fs_states = figure('Color','w');
tl_states = tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

tl_states.Position(2) = 0.16;
tl_states.Position(4) = 0.74;

nexttile(1);
hold on;
box on;

plot(t1, X1(:,1)/1e5, 'b-', 'LineWidth', 1.4, 'HandleVisibility','off');
plot(t1, X1(:,2)/1e5, 'b--', 'LineWidth', 1.4, 'HandleVisibility','off');
plot(t2, X2(:,1)/1e5, 'r-', 'LineWidth', 1.4, 'HandleVisibility','off');
plot(t2, X2(:,2)/1e5, 'r--', 'LineWidth', 1.4, 'HandleVisibility','off');

xlabel('Time [s]');
ylabel('\Delta p [bar]', 'Interpreter','tex');
title('Chamber pressure', 'Interpreter','tex');

nexttile(2);
hold on;
box on;

plot(t1, X1(:,5)*1e3, 'b-', 'LineWidth', 1.5, 'HandleVisibility','off');
plot(t2, X2(:,5)*1e3, 'r-', 'LineWidth', 1.5, 'HandleVisibility','off');

xlabel('Time [s]');
ylabel('\Delta x_v [mm]', 'Interpreter','tex');
title('Servovalve spool displacement', 'Interpreter','tex');

nexttile(3);
hold on;
box on;

plot(t1, u1, 'b-', 'LineWidth', 1.5, 'HandleVisibility','off');
plot(t2, u2, 'r-', 'LineWidth', 1.5, 'HandleVisibility','off');
yline(u_max, 'k--', 'LineWidth', 1.0, 'HandleVisibility','off');
yline(-u_max, 'k--', 'LineWidth', 1.0, 'HandleVisibility','off');

xlabel('Time [s]');
ylabel('u(t) [V]', 'Interpreter','tex');
title('Required control voltage', 'Interpreter','tex');

add_overlay_legend(fig_fs_states, { ...
    {'b-',  'LQR cons. \Delta p_1 / x_v / u'}; ...
    {'b--', 'LQR cons. \Delta p_2'}; ...
    {'r-',  'LQR aggr. \Delta p_1 / x_v / u'}; ...
    {'r--', 'LQR aggr. \Delta p_2'}}, 4);

sgtitle(sprintf('Tracking variables at %.1f Hz | p_s = %d bar | %s | %s', ...
    f_ref_Hz, ps_bar, cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_fs_states = fullfile(figure_path, ...
    'fig_3_06_task2_full_state_tracking_variables_0p5Hz.pdf');

disable_interactivity(fig_fs_states);
exportgraphics(fig_fs_states, file_fs_states, 'ContentType','vector');

%% 22. Task 2 table export and data storage

full_state_gain_table_file = fullfile(data_part3_path, 'part3_task2_full_state_gain_table.csv');
full_state_eigen_table_file = fullfile(data_part3_path, 'part3_task2_full_state_eigen_table.csv');
full_state_modal_table_file = fullfile(data_part3_path, 'part3_task2_full_state_modal_table.csv');
tracking_summary_table_file = fullfile(data_part3_path, 'part3_task2_tracking_summary.csv');
tracking_state_max_table_file = fullfile(data_part3_path, 'part3_task2_tracking_state_max.csv');

writetable(FullStateGainTable, full_state_gain_table_file);
writetable(FullStateEigenTable, full_state_eigen_table_file);
writetable(FullStateModalTable, full_state_modal_table_file);
writetable(TrackingSummaryTable, tracking_summary_table_file);
writetable(TrackingStateMaxTable, tracking_state_max_table_file);

part3_task2_data = struct();
part3_task2_data.project_name = 'REPORT 2 - PART III';
part3_task2_data.author = 'Giulio La Sala';
part3_task2_data.description = 'Part III Task 2 - Full-state feedback control using LQR';
part3_task2_data.source_file = part2b_task4A_file;
part3_task2_data.ps_bar = ps_bar;
part3_task2_data.ps_Pa = ps_Pa;
part3_task2_data.cylinder = cyl_name;
part3_task2_data.valve = valve_name;
part3_task2_data.A_lin = A_lin;
part3_task2_data.B_lin = B_lin;
part3_task2_data.lambda_open = lambda_open;
part3_task2_data.ModeOpen = ModeOpen;
part3_task2_data.scaling.x_scale = x_scale;
part3_task2_data.scaling.Sx = Sx;
part3_task2_data.scaling.A_scaled = A_s;
part3_task2_data.scaling.B_scaled = B_s;
part3_task2_data.scaling.C_xp_scaled = C_xp_s;
part3_task2_data.controllability.rank = rank_Co;
part3_task2_data.controllability.matrix = Co_s;
part3_task2_data.controllability.PBH_mode_controllable = ModeControllable;
part3_task2_data.controllability.uncontrollable_lambda = UncontrollableLambda;
part3_task2_data.controllability.uncontrollable_stable = UncontrollableStable;
part3_task2_data.controllability.stabilizable = SystemStabilizable;
part3_task2_data.LQR.scales.p_ref = p_ref;
part3_task2_data.LQR.scales.xp_ref = xp_ref;
part3_task2_data.LQR.scales.vp_ref = vp_ref;
part3_task2_data.LQR.scales.xv_ref = xv_ref;
part3_task2_data.LQR.scales.vv_ref = vv_ref;
part3_task2_data.LQR.scales.u_ref_scale = u_ref_scale;
part3_task2_data.LQR.Q_base = Q_base;
part3_task2_data.LQR.R_base = R_base;
part3_task2_data.Controller1.name = 'LQR conservative';
part3_task2_data.Controller1.Q = Q1;
part3_task2_data.Controller1.R = R1;
part3_task2_data.Controller1.G = G_lqr_1;
part3_task2_data.Controller1.A_cl = A_cl_1;
part3_task2_data.Controller1.lambda = lambda_cl_1;
part3_task2_data.Controller1.Mode = ModeLQR1;
part3_task2_data.Controller1.Gref_dc = Gref_dc_1;
part3_task2_data.Controller1.Gref = Gref_1;
part3_task2_data.Controller1.H_dc = H_dc_1;
part3_task2_data.Controller1.H_low = H_low_1;
part3_task2_data.Controller1.phase_low_deg = phase_low_1_deg;
part3_task2_data.Controller2.name = 'LQR aggressive';
part3_task2_data.Controller2.Q = Q2;
part3_task2_data.Controller2.R = R2;
part3_task2_data.Controller2.G = G_lqr_2;
part3_task2_data.Controller2.A_cl = A_cl_2;
part3_task2_data.Controller2.lambda = lambda_cl_2;
part3_task2_data.Controller2.Mode = ModeLQR2;
part3_task2_data.Controller2.Gref_dc = Gref_dc_2;
part3_task2_data.Controller2.Gref = Gref_2;
part3_task2_data.Controller2.H_dc = H_dc_2;
part3_task2_data.Controller2.H_low = H_low_2;
part3_task2_data.Controller2.phase_low_deg = phase_low_2_deg;
part3_task2_data.FullStateGainTable = FullStateGainTable;
part3_task2_data.FullStateEigenTable = FullStateEigenTable;
part3_task2_data.FullStateModalTable = FullStateModalTable;
part3_task2_data.TrackingSummaryTable = TrackingSummaryTable;
part3_task2_data.TrackingStateMaxTable = TrackingStateMaxTable;
part3_task2_data.LQRTrackingDifferenceTable = LQRTrackingDifferenceTable;
part3_task2_data.tracking.f_ref_Hz = f_ref_Hz;
part3_task2_data.tracking.omega_ref = omega_ref;
part3_task2_data.tracking.r_amp = r_amp;
part3_task2_data.tracking.t_final = t_final;
part3_task2_data.tracking.t_ss_start = t_ss_start;
part3_task2_data.tracking.Controller1.t = t1;
part3_task2_data.tracking.Controller1.X = X1;
part3_task2_data.tracking.Controller1.r = r1;
part3_task2_data.tracking.Controller1.u = u1;
part3_task2_data.tracking.Controller1.x_amp_ss = x1_amp_ss;
part3_task2_data.tracking.Controller1.tracking_gain = tracking_gain_1;
part3_task2_data.tracking.Controller1.tracking_phase_deg = tracking_phase_1_deg;
part3_task2_data.tracking.Controller1.u_abs_max = u1_abs_max;
part3_task2_data.tracking.Controller2.t = t2;
part3_task2_data.tracking.Controller2.X = X2;
part3_task2_data.tracking.Controller2.r = r2;
part3_task2_data.tracking.Controller2.u = u2;
part3_task2_data.tracking.Controller2.x_amp_ss = x2_amp_ss;
part3_task2_data.tracking.Controller2.tracking_gain = tracking_gain_2;
part3_task2_data.tracking.Controller2.tracking_phase_deg = tracking_phase_2_deg;
part3_task2_data.tracking.Controller2.u_abs_max = u2_abs_max;
part3_task2_data.figures.eigenvalues = file_fs_eig;
part3_task2_data.figures.tracking = file_fs_track;
part3_task2_data.figures.full_state_tracking_variables = file_fs_states;
part3_task2_data.paths.full_state_gain_table_csv = full_state_gain_table_file;
part3_task2_data.paths.full_state_eigen_table_csv = full_state_eigen_table_file;
part3_task2_data.paths.full_state_modal_table_csv = full_state_modal_table_file;
part3_task2_data.paths.tracking_summary_table_csv = tracking_summary_table_file;
part3_task2_data.paths.tracking_state_max_table_csv = tracking_state_max_table_file;

task2_file = fullfile(data_part3_path, ...
    'part3_task2_full_state_feedback_LQR.mat');

save(task2_file, 'part3_task2_data');

fprintf('\nTask 2 data saved\n%s\n', task2_file);

%% 23. Task 3 sinusoidal controlled response setup

fprintf('\nTask 3 sinusoidal controlled response\n');

u_perc_task3 = [5 40 90];
u_amp_task3 = (u_perc_task3/100)*u_max;

f_fixed_task3_Hz = [0.5 5 10 20 50];
f_90_omega_v_task3_Hz = 0.90*par.omega_v/(2*pi);
f_vec_task3_Hz = [f_fixed_task3_Hz f_90_omega_v_task3_Hz];

f_labels_task3 = { ...
    '0p5Hz', ...
    '5Hz', ...
    '10Hz', ...
    '20Hz', ...
    '50Hz', ...
    '90omega_v'};

nFreq_task3 = numel(f_vec_task3_Hz);
nAmp_task3 = numel(u_amp_task3);

tspan_task3 = [0 5];
X0_task3 = zeros(6,1);

max_f_task3 = max(f_vec_task3_Hz);

opts_task3 = odeset( ...
    'RelTol', 1e-7, ...
    'AbsTol', 1e-9, ...
    'MaxStep', min(1e-3, 1/(200*max_f_task3)));

fprintf('\nTask 3 input set\n');
fprintf('Input voltage range: u in [-%.1f, %.1f] V\n', u_max, u_max);

for ia = 1:nAmp_task3
    fprintf('Amplitude %.0f %% -> u_amp = %.3f V\n', ...
        u_perc_task3(ia), u_amp_task3(ia));
end

for jf = 1:nFreq_task3
    fprintf('Frequency case %d: f = %.6f Hz\n', jf, f_vec_task3_Hz(jf));
end

%% 24. Task 3 control cases

ControlCase = struct([]);

ControlCase(1).name = 'Open-loop';
ControlCase(1).shortname = 'OL';
ControlCase(1).G = zeros(1,6);
ControlCase(1).A_cl = A_lin;

ControlCase(2).name = 'Selected PD';
ControlCase(2).shortname = 'PD';
ControlCase(2).G = G_selected;
ControlCase(2).A_cl = A_selected;

ControlCase(3).name = 'LQR conservative';
ControlCase(3).shortname = 'LQR1';
ControlCase(3).G = G_lqr_1;
ControlCase(3).A_cl = A_cl_1;

ControlCase(4).name = 'LQR aggressive';
ControlCase(4).shortname = 'LQR2';
ControlCase(4).G = G_lqr_2;
ControlCase(4).A_cl = A_cl_2;

nCtrl_task3 = numel(ControlCase);
colors_ctrl = lines(nCtrl_task3);

fprintf('\nTask 3 control cases\n');

for ic = 1:nCtrl_task3

    lambda_i = eig(ControlCase(ic).A_cl);

    fprintf('\n%s\n', ControlCase(ic).name);
    fprintf('G = [');
    fprintf(' %.4e', ControlCase(ic).G);
    fprintf(' ]\n');
    fprintf('max real(lambda) = %.6e rad/s\n', max(real(lambda_i)));

    if all(real(lambda_i) < 0)
        fprintf('stability check = stable\n');
    else
        fprintf('stability check = not stable\n');
    end

end

%% 25. Task 3 simulation loop

SimTask3 = struct([]);
Task3SummaryRows = [];
row_counter_task3 = 0;

for jf = 1:nFreq_task3

    f_Hz = f_vec_task3_Hz(jf);
    omega_in = 2*pi*f_Hz;

    fprintf('\nTask 3 frequency case: f = %.6f Hz\n', f_Hz);

    SimTask3(jf).frequency_Hz = f_Hz;
    SimTask3(jf).omega_input_rad_s = omega_in;
    SimTask3(jf).AmplitudeCases = struct([]);

    for ia = 1:nAmp_task3

        u_amp = u_amp_task3(ia);
        u_percent = u_perc_task3(ia);
        u_ref_fun = @(t) u_amp*sin(omega_in*t);

        fprintf('Amplitude case: %.0f %% | u_amp = %.3f V\n', ...
            u_percent, u_amp);

        SimTask3(jf).AmplitudeCases(ia).u_percent = u_percent;
        SimTask3(jf).AmplitudeCases(ia).u_amp = u_amp;
        SimTask3(jf).AmplitudeCases(ia).Control = struct([]);

        for ic = 1:nCtrl_task3

            G_i = ControlCase(ic).G;
            A_cl_i = ControlCase(ic).A_cl;

            ode_fun = @(t,X) A_cl_i*X + B_lin*u_ref_fun(t);
            [t,X] = ode15s(ode_fun, tspan_task3, X0_task3, opts_task3);

            u_ref_t = u_amp*sin(omega_in*t);
            u_actual_t = u_ref_t - X*G_i.';

            Dp1 = X(:,1);
            Dp2 = X(:,2);
            Dxp = X(:,3);
            Dvp = X(:,4);
            Dxv = X(:,5);
            Dvv = X(:,6);

            q1 = Kq1*Dxv - Kc1*Dp1;
            q2 = Kq2*Dxv + Kc2*Dp2;

            metrics = compute_task3_metrics( ...
                t, Dp1, Dp2, Dxp, Dvp, Dxv, Dvv, ...
                q1, q2, u_ref_t, u_actual_t, ...
                f_Hz, tspan_task3, u_max);

            check_task3_limits( ...
                ControlCase(ic).name, u_percent, f_Hz, ...
                metrics.max_abs_Dxp, metrics.max_abs_Dxv, ...
                par, u_max, task4A_linearized_data.L_task4);

            fprintf('\n%s\n', ControlCase(ic).name);
            fprintf('max |Delta xp(t)|      = %.6f mm\n', metrics.max_abs_Dxp*1e3);
            fprintf('peak-to-peak Delta xp  = %.6f mm\n', metrics.peak_to_peak_Dxp*1e3);
            fprintf('RMS Delta xp           = %.6f mm\n', metrics.rms_Dxp*1e3);
            fprintf('max |Delta vp(t)|      = %.6f mm/s\n', metrics.max_abs_Dvp*1e3);
            fprintf('max |Delta p1(t)|      = %.6f bar\n', metrics.max_abs_Dp1/1e5);
            fprintf('max |Delta p2(t)|      = %.6f bar\n', metrics.max_abs_Dp2/1e5);
            fprintf('max |Delta xv(t)|      = %.6f um\n', metrics.max_abs_Dxv*1e6);
            fprintf('max |Delta vv(t)|      = %.6f mm/s\n', metrics.max_abs_Dvv*1e3);
            fprintf('required max flow      = %.6f L/min\n', metrics.q_required*60000);
            fprintf('max |u_actual(t)|      = %.6f V\n', metrics.max_abs_u_actual);
            fprintf('SS max |Delta xp(t)|   = %.6f mm\n', metrics.max_abs_Dxp_ss*1e3);
            fprintf('SS required max flow   = %.6f L/min\n', metrics.q_required_ss*60000);
            fprintf('SS max |u_actual(t)|   = %.6f V\n', metrics.max_abs_u_actual_ss);

            SimTask3(jf).AmplitudeCases(ia).Control(ic).controller = ControlCase(ic).name;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).shortname = ControlCase(ic).shortname;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).G = G_i;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).A_cl = A_cl_i;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).u_percent = u_percent;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).u_amp = u_amp;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).t = t;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).X = X;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).u_ref = u_ref_t;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).u_actual = u_actual_t;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Dp1 = Dp1;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Dp2 = Dp2;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Dxp = Dxp;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Dvp = Dvp;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Dxv = Dxv;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Dvv = Dvv;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).q1 = q1;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).q2 = q2;
            SimTask3(jf).AmplitudeCases(ia).Control(ic).Metrics = metrics;

            row_counter_task3 = row_counter_task3 + 1;

            Task3SummaryRows = [Task3SummaryRows; ...
                row_counter_task3, ...
                ic, ...
                f_Hz, ...
                u_percent, ...
                u_amp, ...
                metrics.max_abs_Dxp*1e3, ...
                metrics.peak_to_peak_Dxp*1e3, ...
                metrics.rms_Dxp*1e3, ...
                metrics.max_abs_Dvp*1e3, ...
                metrics.max_abs_Dp1/1e5, ...
                metrics.max_abs_Dp2/1e5, ...
                metrics.max_abs_Dxv*1e6, ...
                metrics.max_abs_Dvv*1e3, ...
                metrics.q1_abs_max*60000, ...
                metrics.q2_abs_max*60000, ...
                metrics.q_required*60000, ...
                metrics.max_abs_u_ref, ...
                metrics.max_abs_u_actual, ...
                metrics.voltage_within_limit, ...
                metrics.final_window_start_s, ...
                metrics.max_abs_Dxp_ss*1e3, ...
                metrics.peak_to_peak_Dxp_ss*1e3, ...
                metrics.rms_Dxp_ss*1e3, ...
                metrics.max_abs_Dvp_ss*1e3, ...
                metrics.max_abs_Dp1_ss/1e5, ...
                metrics.max_abs_Dp2_ss/1e5, ...
                metrics.max_abs_Dxv_ss*1e6, ...
                metrics.max_abs_Dvv_ss*1e3, ...
                metrics.q1_abs_max_ss*60000, ...
                metrics.q2_abs_max_ss*60000, ...
                metrics.q_required_ss*60000, ...
                metrics.max_abs_u_actual_ss];

        end
    end
end

%% 26. Task 3 summary table

ControllerName_task3 = strings(row_counter_task3,1);

for ir = 1:row_counter_task3
    controller_index = Task3SummaryRows(ir,2);
    ControllerName_task3(ir) = string(ControlCase(controller_index).name);
end

Task3_TimeResponseTable = array2table(Task3SummaryRows, ...
    'VariableNames', { ...
        'RowIndex', ...
        'ControllerIndex', ...
        'Frequency_Hz', ...
        'Input_percent', ...
        'Input_V', ...
        'Max_abs_Dxp_mm', ...
        'Peak_to_peak_Dxp_mm', ...
        'RMS_Dxp_mm', ...
        'Max_abs_Dvp_mm_s', ...
        'Max_abs_Dp1_bar', ...
        'Max_abs_Dp2_bar', ...
        'Max_abs_Dxv_um', ...
        'Max_abs_Dvv_mm_s', ...
        'Max_abs_q1_L_min', ...
        'Max_abs_q2_L_min', ...
        'Required_flow_L_min', ...
        'Max_abs_u_ref_V', ...
        'Max_abs_u_actual_V', ...
        'Voltage_within_limit', ...
        'SS_window_start_s', ...
        'SS_Max_abs_Dxp_mm', ...
        'SS_Peak_to_peak_Dxp_mm', ...
        'SS_RMS_Dxp_mm', ...
        'SS_Max_abs_Dvp_mm_s', ...
        'SS_Max_abs_Dp1_bar', ...
        'SS_Max_abs_Dp2_bar', ...
        'SS_Max_abs_Dxv_um', ...
        'SS_Max_abs_Dvv_mm_s', ...
        'SS_Max_abs_q1_L_min', ...
        'SS_Max_abs_q2_L_min', ...
        'SS_Required_flow_L_min', ...
        'SS_Max_abs_u_actual_V'});

Task3_TimeResponseTable.Controller = ControllerName_task3;
Task3_TimeResponseTable = movevars(Task3_TimeResponseTable, ...
    'Controller', 'After', 'ControllerIndex');

disp(' ');
disp('Task 3 time-response summary');
disp(Task3_TimeResponseTable);

%% 27. Task 3 Plots - piston response

if PD_is_effective
    plot_ctrl_idx = [1 2 3 4];
    plot_ctrl_labels = { ...
        'Open-loop', ...
        'Selected PD', ...
        'LQR conservative', ...
        'LQR aggressive'};
else
    plot_ctrl_idx = [1 3 4];
    plot_ctrl_labels = { ...
        'Open-loop', ...
        'LQR conservative', ...
        'LQR aggressive'};
end

amp_colors = lines(nAmp_task3);
freq_report_idx = 1:nFreq_task3;
Task3_ReportFigureFiles = strings(numel(freq_report_idx),1);
fig_number_task3 = 7;

for kk = 1:numel(freq_report_idx)

    jf = freq_report_idx(kk);
    f_Hz = f_vec_task3_Hz(jf);

    fig_task3_report = figure('Color','w');
    tl_task3_report = tiledlayout(numel(plot_ctrl_idx),1, ...
        'TileSpacing','compact', ...
        'Padding','compact');

    tl_task3_report.Position(2) = 0.16;
    tl_task3_report.Position(4) = 0.74;

    for ir = 1:numel(plot_ctrl_idx)

        ic = plot_ctrl_idx(ir);

        nexttile;
        hold on;
        box on;

        for ia = 1:nAmp_task3

            S = SimTask3(jf).AmplitudeCases(ia).Control(ic);

            plot(S.t, S.Dxp*1e3, ...
                'Color', amp_colors(ia,:), ...
                'LineWidth', 1.5, ...
                'HandleVisibility','off');

        end

        ylabel('\Delta x_p [mm]', 'Interpreter','tex');
        title(sprintf('%s', plot_ctrl_labels{ir}), 'Interpreter','tex');

        if ir == numel(plot_ctrl_idx)
            xlabel('Time [s]');
        else
            set(gca, 'XTickLabel', []);
        end

    end

    legend_specs = cell(nAmp_task3,1);

    for ia = 1:nAmp_task3
        legend_specs{ia} = {'-', sprintf('u = %.2f V sin(2\\pi %.2f t)', ...
            u_amp_task3(ia), f_Hz)};
    end

    add_overlay_legend(fig_task3_report, legend_specs, nAmp_task3, amp_colors);

    sgtitle(sprintf('Piston response to sinusoidal servovalve input | f = %.3f Hz', f_Hz), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');

    file_task3_report = fullfile(figure_path, ...
        sprintf('fig_3_%02d_task3_report_piston_response_%s.pdf', ...
        fig_number_task3, f_labels_task3{jf}));

    disable_interactivity(fig_task3_report);
    exportgraphics(fig_task3_report, file_task3_report, 'ContentType','vector');

    Task3_ReportFigureFiles(kk) = string(file_task3_report);
    fig_number_task3 = fig_number_task3 + 1;

end

%% 28. Task 3 Plot - maximum piston stroke 

fig_task3_stroke = figure('Color','w');
tl_task3_stroke = tiledlayout(1,nAmp_task3, ...
    'TileSpacing','compact', ...
    'Padding','compact');

tl_task3_stroke.Position(2) = 0.17;
tl_task3_stroke.Position(4) = 0.72;

for ia = 1:nAmp_task3

    nexttile;
    hold on;
    box on;

    for ir = 1:numel(plot_ctrl_idx)

        ic = plot_ctrl_idx(ir);

        idx = Task3_TimeResponseTable.ControllerIndex == ic & ...
              Task3_TimeResponseTable.Input_percent == u_perc_task3(ia);

        f_plot = Task3_TimeResponseTable.Frequency_Hz(idx);
        xp_plot = Task3_TimeResponseTable.SS_Max_abs_Dxp_mm(idx);

        [f_plot, idx_sort] = sort(f_plot);
        xp_plot = xp_plot(idx_sort);

        plot(f_plot, xp_plot, ...
            'o-', ...
            'Color', colors_ctrl(ic,:), ...
            'MarkerSize', 5, ...
            'LineWidth', 1.5, ...
            'HandleVisibility','off');

    end

    set(gca, 'XScale','log');
    xlabel('Frequency [Hz]');
    ylabel('final-window max |\Delta x_p| [mm]', 'Interpreter','tex');
    title(sprintf('u_{amp} = %.1f V (%d%%)', ...
        u_amp_task3(ia), u_perc_task3(ia)), ...
        'Interpreter','tex');

end

legend_specs = cell(numel(plot_ctrl_idx),1);
legend_colors = zeros(numel(plot_ctrl_idx),3);

for ir = 1:numel(plot_ctrl_idx)
    ic = plot_ctrl_idx(ir);
    legend_specs{ir} = {'o-', ControlCase(ic).name};
    legend_colors(ir,:) = colors_ctrl(ic,:);
end

add_overlay_legend(fig_task3_stroke, legend_specs, numel(plot_ctrl_idx), legend_colors);

sgtitle('Piston stroke vs excitation frequency', ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_task3_stroke_summary = fullfile(figure_path, ...
    sprintf('fig_3_%02d_task3_max_piston_stroke_vs_frequency.pdf', ...
    fig_number_task3));

disable_interactivity(fig_task3_stroke);
exportgraphics(fig_task3_stroke, file_task3_stroke_summary, 'ContentType','vector');
fig_number_task3 = fig_number_task3 + 1;

%% 29. Task 3 Plot - maximum control voltage

fig_task3_voltage = figure('Color','w');
tl_task3_voltage = tiledlayout(1,nAmp_task3, ...
    'TileSpacing','compact', ...
    'Padding','compact');

tl_task3_voltage.Position(2) = 0.17;
tl_task3_voltage.Position(4) = 0.72;

for ia = 1:nAmp_task3

    nexttile;
    hold on;
    box on;

    for ir = 1:numel(plot_ctrl_idx)

        ic = plot_ctrl_idx(ir);

        idx = Task3_TimeResponseTable.ControllerIndex == ic & ...
              Task3_TimeResponseTable.Input_percent == u_perc_task3(ia);

        f_plot = Task3_TimeResponseTable.Frequency_Hz(idx);
        u_plot = Task3_TimeResponseTable.SS_Max_abs_u_actual_V(idx);

        [f_plot, idx_sort] = sort(f_plot);
        u_plot = u_plot(idx_sort);

        plot(f_plot, u_plot, ...
            'o-', ...
            'Color', colors_ctrl(ic,:), ...
            'MarkerSize', 5, ...
            'LineWidth', 1.5, ...
            'HandleVisibility','off');

    end

    yline(u_max, 'r--', 'LineWidth', 1.0, 'HandleVisibility','off');
    set(gca, 'XScale','log');

    xlabel('Frequency [Hz]');
    ylabel('final-window max |u(t)| [V]', 'Interpreter','tex');
    title(sprintf('u_{amp} = %.1f V (%d%%)', ...
        u_amp_task3(ia), u_perc_task3(ia)), ...
        'Interpreter','tex');

end

legend_specs = cell(numel(plot_ctrl_idx)+1,1);
legend_colors = zeros(numel(plot_ctrl_idx)+1,3);

for ir = 1:numel(plot_ctrl_idx)
    ic = plot_ctrl_idx(ir);
    legend_specs{ir} = {'o-', ControlCase(ic).name};
    legend_colors(ir,:) = colors_ctrl(ic,:);
end

legend_specs{end} = {'r--', '\pm 10 V limit'};
legend_colors(end,:) = [1 0 0];

add_overlay_legend(fig_task3_voltage, legend_specs, numel(plot_ctrl_idx)+1, legend_colors);

sgtitle('Control voltage vs excitation frequency', ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_task3_voltage_summary = fullfile(figure_path, ...
    sprintf('fig_3_%02d_task3_max_control_voltage_vs_frequency.pdf', ...
    fig_number_task3));

disable_interactivity(fig_task3_voltage);
exportgraphics(fig_task3_voltage, file_task3_voltage_summary, 'ContentType','vector');

%% 30. Task 3 table export and data storage

Task3_AllFigureFiles = [ ...
    Task3_ReportFigureFiles(:); ...
    string(file_task3_stroke_summary); ...
    string(file_task3_voltage_summary)];

task3_summary_table_file = fullfile(data_part3_path, 'part3_task3_time_response_summary.csv');
writetable(Task3_TimeResponseTable, task3_summary_table_file);

part3_task3_data = struct();
part3_task3_data.project_name = 'REPORT 2 - PART III';
part3_task3_data.author = 'Giulio La Sala';
part3_task3_data.description = 'Part III Task 3 - Time-domain piston response to sinusoidal servovalve input signals';
part3_task3_data.source_file = part2b_task4A_file;
part3_task3_data.ps_bar = ps_bar;
part3_task3_data.ps_Pa = ps_Pa;
part3_task3_data.cylinder = cyl_name;
part3_task3_data.valve = valve_name;
part3_task3_data.A_lin = A_lin;
part3_task3_data.B_lin = B_lin;
part3_task3_data.par = par;
part3_task3_data.input.u_max = u_max;
part3_task3_data.input.u_percent = u_perc_task3;
part3_task3_data.input.u_amp = u_amp_task3;
part3_task3_data.input.f_vec_Hz = f_vec_task3_Hz;
part3_task3_data.input.f_labels = f_labels_task3;
part3_task3_data.input.f_90_omega_v_Hz = f_90_omega_v_task3_Hz;
part3_task3_data.input.tspan = tspan_task3;
part3_task3_data.ControlCase = ControlCase;
part3_task3_data.SimTask3 = SimTask3;
part3_task3_data.SummaryTable = Task3_TimeResponseTable;
part3_task3_data.figures.report_piston_response = Task3_ReportFigureFiles;
part3_task3_data.figures.max_stroke_vs_frequency = file_task3_stroke_summary;
part3_task3_data.figures.max_control_voltage_vs_frequency = file_task3_voltage_summary;
part3_task3_data.figures.all = Task3_AllFigureFiles;
part3_task3_data.paths.summary_table_csv = task3_summary_table_file;

task3_file = fullfile(data_part3_path, ...
    'part3_task3_time_response_to_servovalve_input_signals.mat');

save(task3_file, 'part3_task3_data');

fprintf('\nTask 3 data saved\n%s\n', task3_file);

%% 31. Final combined data storage

part3_data = struct();
part3_data.project_name = 'REPORT 2 - PART III';
part3_data.author = 'Giulio La Sala';
part3_data.description = 'PD, LQR, and time-domain control analysis of the selected servo-hydraulic cylinder';
part3_data.date_created = datestr(now, 'yyyy-mm-dd HH:MM:SS');
part3_data.paths.script_path = script_path;
part3_data.paths.root_path = root_path;
part3_data.paths.data_path = data_part3_path;
part3_data.paths.figure_path = figure_path;
part3_data.paths.task1_file = task1_file;
part3_data.paths.task2_file = task2_file;
part3_data.paths.task3_file = task3_file;
part3_data.task1 = part3_task1_data;
part3_data.task2 = part3_task2_data;
part3_data.task3 = part3_task3_data;

part3_file = fullfile(data_part3_path, 'part3_complete_control_results.mat');
save(part3_file, 'part3_data');

fprintf('\nPart III complete data saved\n%s\n', part3_file);

%% 32. Task 3 Plots - piston response zoomed in 0-1 s
%  Same figures as Section 27, but zoomed on the time interval 0-1 s.
%  No figure paths are stored in a structure or array.

if PD_is_effective
    plot_ctrl_idx = [1 2 3 4];
    plot_ctrl_labels = { ...
        'Open-loop', ...
        'Selected PD', ...
        'LQR conservative', ...
        'LQR aggressive'};
else
    plot_ctrl_idx = [1 3 4];
    plot_ctrl_labels = { ...
        'Open-loop', ...
        'LQR conservative', ...
        'LQR aggressive'};
end

amp_colors = lines(nAmp_task3);
freq_report_idx = 1:nFreq_task3;

fig_number_task3_zoom = 15;

for kk = 1:numel(freq_report_idx)

    jf = freq_report_idx(kk);
    f_Hz = f_vec_task3_Hz(jf);

    fig_task3_zoom = figure('Color','w');

    tl_task3_zoom = tiledlayout(numel(plot_ctrl_idx),1, ...
        'TileSpacing','compact', ...
        'Padding','compact');

    tl_task3_zoom.Position(2) = 0.16;
    tl_task3_zoom.Position(4) = 0.74;

    for ir = 1:numel(plot_ctrl_idx)

        ic = plot_ctrl_idx(ir);

        nexttile;
        hold on;
        box on;

        for ia = 1:nAmp_task3

            S = SimTask3(jf).AmplitudeCases(ia).Control(ic);

            plot(S.t, S.Dxp*1e3, ...
                'Color', amp_colors(ia,:), ...
                'LineWidth', 1.5, ...
                'HandleVisibility','off');

        end

        xlim([0 1]);

        ylabel('\Delta x_p [mm]', 'Interpreter','tex');
        title(sprintf('%s', plot_ctrl_labels{ir}), 'Interpreter','tex');

        if ir == numel(plot_ctrl_idx)
            xlabel('Time [s]');
        else
            set(gca, 'XTickLabel', []);
        end

    end

    legend_specs = cell(nAmp_task3,1);

    for ia = 1:nAmp_task3
        legend_specs{ia} = {'-', sprintf('u = %.2f V sin(2\\pi %.2f t)', ...
            u_amp_task3(ia), f_Hz)};
    end

    add_overlay_legend(fig_task3_zoom, legend_specs, nAmp_task3, amp_colors);

    sgtitle(sprintf('Piston response to sinusoidal servovalve input | f = %.3f Hz | zoom 0-1 s', f_Hz), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');

    file_task3_zoom = fullfile(figure_path, ...
        sprintf('fig_3_%02d_task3_report_piston_response_%s_zoom_0_1s.pdf', ...
        fig_number_task3_zoom, f_labels_task3{jf}));

    disable_interactivity(fig_task3_zoom);
    exportgraphics(fig_task3_zoom, file_task3_zoom, 'ContentType','vector');

    fig_number_task3_zoom = fig_number_task3_zoom + 1;

end

%% Local function: classify eigenvalue modes

function Mode = classify_modes(lambda, omega_v)
%CLASSIFY_MODES Separate hydraulic, real, and valve modes.

    lambda = lambda(:);
    tol_imag = 1e-6;

    idx_complex = abs(imag(lambda)) > tol_imag;
    idx_real = abs(imag(lambda)) <= tol_imag;

    lambda_complex = lambda(idx_complex);
    lambda_real = lambda(idx_real);

    idx_valve_complex = abs(imag(lambda_complex)) > 0.75*omega_v;

    lambda_valve = lambda_complex(idx_valve_complex);
    lambda_hyd = lambda_complex(~idx_valve_complex);

    if isempty(lambda_hyd) && ~isempty(lambda_complex)

        [~, idx_sort] = sort(abs(imag(lambda_complex)), 'ascend');

        if numel(idx_sort) >= 2
            lambda_hyd = lambda_complex(idx_sort(1:2));
            lambda_valve = lambda_complex(idx_sort(3:end));
        else
            lambda_hyd = lambda_complex(idx_sort);
            lambda_valve = [];
        end

    end

    if ~isempty(lambda_hyd)
        [~, idx] = sort(imag(lambda_hyd), 'descend');
        lambda_hyd = lambda_hyd(idx);
    end

    if ~isempty(lambda_valve)
        [~, idx] = sort(imag(lambda_valve), 'descend');
        lambda_valve = lambda_valve(idx);
    end

    if ~isempty(lambda_real)
        [~, idx] = sort(real(lambda_real), 'descend');
        lambda_real = lambda_real(idx);
    end

    Mode.lambda_hyd = lambda_hyd;
    Mode.lambda_real = lambda_real;
    Mode.lambda_valve = lambda_valve;

    if ~isempty(lambda_hyd)

        lambda_h = lambda_hyd(1);

        Mode.hyd_sigma = real(lambda_h);
        Mode.hyd_omega = abs(lambda_h);
        Mode.hyd_freq_Hz = abs(imag(lambda_h))/(2*pi);

        if abs(lambda_h) > 0
            Mode.hyd_zeta = -real(lambda_h)/abs(lambda_h);
        else
            Mode.hyd_zeta = NaN;
        end

    else

        Mode.hyd_sigma = NaN;
        Mode.hyd_omega = NaN;
        Mode.hyd_freq_Hz = NaN;
        Mode.hyd_zeta = NaN;

    end

end

%% Local function: print modal classification

function print_mode_classification(Mode)
%PRINT_MODE_CLASSIFICATION Print the modal groups produced by classify_modes.

    fprintf('Hydraulic oscillatory mode:\n');
    for k = 1:numel(Mode.lambda_hyd)
        fprintf('  %+12.4f %+12.4fi rad/s\n', ...
            real(Mode.lambda_hyd(k)), imag(Mode.lambda_hyd(k)));
    end

    fprintf('Slow real modes:\n');
    for k = 1:numel(Mode.lambda_real)
        fprintf('  %+12.4f %+12.4fi rad/s\n', ...
            real(Mode.lambda_real(k)), imag(Mode.lambda_real(k)));
    end

    fprintf('Valve mode:\n');
    for k = 1:numel(Mode.lambda_valve)
        fprintf('  %+12.4f %+12.4fi rad/s\n', ...
            real(Mode.lambda_valve(k)), imag(Mode.lambda_valve(k)));
    end

    fprintf('\nHydraulic mode properties:\n');
    fprintf('  sigma_hyd = %.6f rad/s\n', Mode.hyd_sigma);
    fprintf('  omega_hyd = %.6f rad/s\n', Mode.hyd_omega);
    fprintf('  f_hyd     = %.6f Hz\n', Mode.hyd_freq_Hz);
    fprintf('  zeta_hyd  = %.6f\n', Mode.hyd_zeta);

end

%% Local function: sort reduced modes

function lambda_sorted = sort_reduced_modes(lambda_in)
%SORT_REDUCED_MODES Sort complex and real modes for comparison plots.

    lambda_in = lambda_in(:);
    tol_imag = 1e-8;

    lambda_complex = lambda_in(abs(imag(lambda_in)) > tol_imag);
    lambda_real = lambda_in(abs(imag(lambda_in)) <= tol_imag);

    if ~isempty(lambda_complex)
        [~, idx_c] = sort(imag(lambda_complex), 'descend');
        lambda_complex = lambda_complex(idx_c);
    end

    if ~isempty(lambda_real)
        [~, idx_r] = sort(real(lambda_real), 'descend');
        lambda_real = lambda_real(idx_r);
    end

    lambda_sorted = [lambda_complex; lambda_real];

end

%% Local function: build eigenvalue table

function EigenTable = build_eigen_table(ControllerLabel, LambdaCell)
%BUILD_EIGEN_TABLE Create an eigenvalue table for multiple controllers.

    EigenSummary = [];

    for ic = 1:numel(ControllerLabel)

        lambda_i = LambdaCell{ic};

        for k = 1:numel(lambda_i)

            lambda_k = lambda_i(k);

            if abs(lambda_k) > 0
                zeta_i = -real(lambda_k)/abs(lambda_k);
            else
                zeta_i = NaN;
            end

            freq_i = abs(imag(lambda_k))/(2*pi);

            EigenSummary = [EigenSummary; ...
                ic, k, real(lambda_k), imag(lambda_k), freq_i, zeta_i];

        end
    end

    EigenTable = array2table(EigenSummary, ...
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

%% Local function: build modal table

function ModalTable = build_modal_table(ControllerLabel, LambdaCell, ModeCell)
%BUILD_MODAL_TABLE Create a compact modal summary for multiple controllers.

    nController = numel(ControllerLabel);

    Hydraulic_sigma_rad_s = NaN(nController,1);
    Hydraulic_frequency_Hz = NaN(nController,1);
    Hydraulic_zeta = NaN(nController,1);

    Valve_sigma_rad_s = NaN(nController,1);
    Valve_frequency_Hz = NaN(nController,1);
    Valve_zeta = NaN(nController,1);

    Dominant_real_pole_rad_s = NaN(nController,1);

    for ic = 1:nController

        Mode_i = ModeCell{ic};
        lambda_i = LambdaCell{ic};

        Hydraulic_sigma_rad_s(ic) = Mode_i.hyd_sigma;
        Hydraulic_frequency_Hz(ic) = Mode_i.hyd_freq_Hz;
        Hydraulic_zeta(ic) = Mode_i.hyd_zeta;

        if ~isempty(Mode_i.lambda_valve)

            lambda_v = Mode_i.lambda_valve(1);

            Valve_sigma_rad_s(ic) = real(lambda_v);
            Valve_frequency_Hz(ic) = abs(imag(lambda_v))/(2*pi);

            if abs(lambda_v) > 0
                Valve_zeta(ic) = -real(lambda_v)/abs(lambda_v);
            end

        end

        Dominant_real_pole_rad_s(ic) = max(real(lambda_i));

    end

    ModalTable = table( ...
        ControllerLabel(:), ...
        Hydraulic_sigma_rad_s, ...
        Hydraulic_frequency_Hz, ...
        Hydraulic_zeta, ...
        Valve_sigma_rad_s, ...
        Valve_frequency_Hz, ...
        Valve_zeta, ...
        Dominant_real_pole_rad_s, ...
        'VariableNames', { ...
            'Controller', ...
            'Hydraulic_sigma_rad_s', ...
            'Hydraulic_frequency_Hz', ...
            'Hydraulic_zeta', ...
            'Valve_sigma_rad_s', ...
            'Valve_frequency_Hz', ...
            'Valve_zeta', ...
            'Dominant_real_pole_rad_s'});

end

%% Local function: build tracking state maximum table

function TrackingStateMaxTable = build_tracking_state_max_table( ...
    ControllerName, X1, X2, u1, u2, idx1_ss, idx2_ss)
%BUILD_TRACKING_STATE_MAX_TABLE Create state maximum table for LQR tracking.

    Max_Dp1_bar = [ ...
        max(abs(X1(idx1_ss,1)))/1e5; ...
        max(abs(X2(idx2_ss,1)))/1e5];

    Max_Dp2_bar = [ ...
        max(abs(X1(idx1_ss,2)))/1e5; ...
        max(abs(X2(idx2_ss,2)))/1e5];

    Max_Dxp_mm = [ ...
        max(abs(X1(idx1_ss,3)))*1e3; ...
        max(abs(X2(idx2_ss,3)))*1e3];

    Max_Dvp_mm_s = [ ...
        max(abs(X1(idx1_ss,4)))*1e3; ...
        max(abs(X2(idx2_ss,4)))*1e3];

    Max_Dxv_mm = [ ...
        max(abs(X1(idx1_ss,5)))*1e3; ...
        max(abs(X2(idx2_ss,5)))*1e3];

    Max_Dvv_mm_s = [ ...
        max(abs(X1(idx1_ss,6)))*1e3; ...
        max(abs(X2(idx2_ss,6)))*1e3];

    Max_abs_u_V = [ ...
        max(abs(u1(idx1_ss))); ...
        max(abs(u2(idx2_ss)))];

    TrackingStateMaxTable = table( ...
        ControllerName(:), ...
        Max_Dp1_bar, ...
        Max_Dp2_bar, ...
        Max_Dxp_mm, ...
        Max_Dvp_mm_s, ...
        Max_Dxv_mm, ...
        Max_Dvv_mm_s, ...
        Max_abs_u_V, ...
        'VariableNames', { ...
            'Controller', ...
            'Max_abs_Dp1_bar', ...
            'Max_abs_Dp2_bar', ...
            'Max_abs_Dxp_mm', ...
            'Max_abs_Dvp_mm_s', ...
            'Max_abs_Dxv_mm', ...
            'Max_abs_Dvv_mm_s', ...
            'Max_abs_u_V'});

end

%% Local function: build LQR tracking difference table

function DifferenceTable = build_lqr_difference_table(t1, X1, u1, t2, X2, u2, t_start, t_end)
%BUILD_LQR_DIFFERENCE_TABLE Compare the two LQR tracking responses.

    t_common = linspace(t_start, t_end, 2000).';

    X1i = interp1(t1, X1, t_common, 'linear');
    X2i = interp1(t2, X2, t_common, 'linear');

    u1i = interp1(t1, u1, t_common, 'linear');
    u2i = interp1(t2, u2, t_common, 'linear');

    max_diff_Dxp_mm = max(abs(X1i(:,3) - X2i(:,3)))*1e3;
    max_diff_Dxv_um = max(abs(X1i(:,5) - X2i(:,5)))*1e6;
    max_diff_u_V = max(abs(u1i - u2i));

    DifferenceTable = table( ...
        max_diff_Dxp_mm, ...
        max_diff_Dxv_um, ...
        max_diff_u_V, ...
        'VariableNames', { ...
            'Max_diff_Dxp_mm', ...
            'Max_diff_Dxv_um', ...
            'Max_diff_u_V'});

    fprintf('\nLQR tracking difference check\n');
    fprintf('max |Dxp_LQR1 - Dxp_LQR2| = %.6e mm\n', max_diff_Dxp_mm);
    fprintf('max |Dxv_LQR1 - Dxv_LQR2| = %.6e um\n', max_diff_Dxv_um);
    fprintf('max |u_LQR1 - u_LQR2|     = %.6e V\n', max_diff_u_V);

end

%% Local function: compute Task 3 metrics

function metrics = compute_task3_metrics( ...
    t, Dp1, Dp2, Dxp, Dvp, Dxv, Dvv, q1, q2, u_ref_t, u_actual_t, ...
    f_Hz, tspan_task3, u_max)
%COMPUTE_TASK3_METRICS Compute full-window and final-window Task 3 metrics.

    metrics.max_abs_Dxp = max(abs(Dxp));
    metrics.peak_to_peak_Dxp = max(Dxp) - min(Dxp);
    metrics.rms_Dxp = sqrt(mean(Dxp.^2));

    metrics.max_abs_Dvp = max(abs(Dvp));
    metrics.max_abs_Dp1 = max(abs(Dp1));
    metrics.max_abs_Dp2 = max(abs(Dp2));
    metrics.max_abs_Dxv = max(abs(Dxv));
    metrics.max_abs_Dvv = max(abs(Dvv));

    metrics.q1_abs_max = max(abs(q1));
    metrics.q2_abs_max = max(abs(q2));
    metrics.q_required = max(metrics.q1_abs_max, metrics.q2_abs_max);

    metrics.max_abs_u_ref = max(abs(u_ref_t));
    metrics.max_abs_u_actual = max(abs(u_actual_t));
    metrics.voltage_within_limit = metrics.max_abs_u_actual <= u_max;

    T_in = 1/f_Hz;
    metrics.final_window_start_s = max(tspan_task3(1), tspan_task3(2) - 2*T_in);

    idx_ss = t >= metrics.final_window_start_s;

    if nnz(idx_ss) < 5
        idx_ss = true(size(t));
        metrics.final_window_start_s = t(1);
    end

    Dxp_ss = Dxp(idx_ss);
    Dvp_ss = Dvp(idx_ss);
    Dp1_ss = Dp1(idx_ss);
    Dp2_ss = Dp2(idx_ss);
    Dxv_ss = Dxv(idx_ss);
    Dvv_ss = Dvv(idx_ss);
    q1_ss = q1(idx_ss);
    q2_ss = q2(idx_ss);
    u_actual_ss = u_actual_t(idx_ss);

    metrics.max_abs_Dxp_ss = max(abs(Dxp_ss));
    metrics.peak_to_peak_Dxp_ss = max(Dxp_ss) - min(Dxp_ss);
    metrics.rms_Dxp_ss = sqrt(mean(Dxp_ss.^2));

    metrics.max_abs_Dvp_ss = max(abs(Dvp_ss));
    metrics.max_abs_Dp1_ss = max(abs(Dp1_ss));
    metrics.max_abs_Dp2_ss = max(abs(Dp2_ss));
    metrics.max_abs_Dxv_ss = max(abs(Dxv_ss));
    metrics.max_abs_Dvv_ss = max(abs(Dvv_ss));

    metrics.q1_abs_max_ss = max(abs(q1_ss));
    metrics.q2_abs_max_ss = max(abs(q2_ss));
    metrics.q_required_ss = max(metrics.q1_abs_max_ss, metrics.q2_abs_max_ss);

    metrics.max_abs_u_actual_ss = max(abs(u_actual_ss));

end

%% Local function: Task 3 physical limit checks

function check_task3_limits(controller_name, u_percent, f_Hz, max_abs_Dxp, max_abs_Dxv, par, u_max, L_task4)
%CHECK_TASK3_LIMITS Print warnings if simplified physical limits are exceeded.

    xp_limit = L_task4/2;

    if max_abs_Dxp > xp_limit
        warning(['Task 3: %s | %.0f%% | f = %.3f Hz exceeds the modelled ', ...
            'physical half-stroke. max |Delta xp| = %.3f mm, limit = %.3f mm.'], ...
            controller_name, u_percent, f_Hz, max_abs_Dxp*1e3, xp_limit*1e3);
    end

    xv_limit = u_max*par.k_v;

    if max_abs_Dxv > xv_limit
        warning(['Task 3: %s | %.0f%% | f = %.3f Hz exceeds nominal spool stroke. ', ...
            'max |Delta xv| = %.3f um, limit = %.3f um. ', ...
            'The linear model does not include spool saturation.'], ...
            controller_name, u_percent, f_Hz, max_abs_Dxv*1e6, xv_limit*1e6);
    end

end

%% Local function: add overlay legend

function add_overlay_legend(fig_handle, legend_specs, nColumns, colors)
%ADD_OVERLAY_LEGEND Create a shared legend under a tiled layout.
%
% legend_specs is a cell array where each row contains {line_style, label}.
% colors is optional. If omitted, MATLAB default colors are used.

    if nargin < 4
        colors = [];
    end

    ax_leg = axes(fig_handle, ...
        'Position',[0 0 1 1], ...
        'Visible','off');

    hold(ax_leg,'on');

    nEntries = numel(legend_specs);
    h_leg = gobjects(nEntries,1);
    labels = cell(nEntries,1);

    for i = 1:nEntries

        line_style = legend_specs{i}{1};
        labels{i} = legend_specs{i}{2};

        if isempty(colors)
            h_leg(i) = plot(ax_leg, NaN, NaN, ...
                line_style, ...
                'LineWidth', 1.5);
        else
            h_leg(i) = plot(ax_leg, NaN, NaN, ...
                line_style, ...
                'Color', colors(i,:), ...
                'LineWidth', 1.5);
        end

    end

    lgd = legend(ax_leg, h_leg, labels, ...
        'Orientation','horizontal', ...
        'Location','southoutside', ...
        'NumColumns',nColumns, ...
        'Interpreter','tex');

    lgd.Box = 'on';
    lgd.FontName = 'Courier New';

    drawnow;
    lgd.Units = 'normalized';

    pos = lgd.Position;
    pos(1) = 0.5 - pos(3)/2;
    pos(2) = 0.035;
    lgd.Position = pos;

end

%% Local function: disable figure interactivity

function disable_interactivity(fig_handle)
%DISABLE_INTERACTIVITY Disable default axes interactivity when supported.

    ax_all = findall(fig_handle, 'Type', 'axes');

    for ia = 1:numel(ax_all)
        try
            disableDefaultInteractivity(ax_all(ia));
        catch
        end
    end

end
