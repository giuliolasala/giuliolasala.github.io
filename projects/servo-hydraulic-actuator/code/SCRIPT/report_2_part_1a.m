%% REPORT 2 - PART I(a)
% Servo Valve Parameter Identification and Dynamic Simulation
%
% Author: Giulio La Sala
%
% This script supports Part I(a) of Report 2 for the course Fluid Power
% and Motion Control. The script identifies the main dynamic parameters of
% a MOOG D765-style servovalve from catalogue and assignment data, simulates
% its time response to a step input, evaluates standard transient metrics,
% and computes the frequency response in Bode form.
%
% Dynamic model:
%
%     x_v'' + 2*zeta*omega_v*x_v' + omega_v^2*x_v = omega_v^2*k_v*u
%
% State vector:
%
%     x = [x_v ; x_v_dot]
%
% State-space form:
%
%     x_dot = A*x + B*u
%     y     = C*x + D*u
%
% Main outputs:
%     1. Identified parameter table
%     2. Time-domain response metrics
%     3. Time-response figure
%     4. Frequency-response figure
%     5. Small-damping illustrative frequency-response figure
%     6. MAT-file containing all relevant numerical results
%     7. CSV files containing the main tables
%
% Notes:
%     - The reference -90 deg phase frequency at 210 bar is read from the
%       MOOG D765 standard-valve catalogue curve for the 40% command signal.
%     - The pressure scaling factors F_p/F_ref are read from the general
%       MOOG pressure-response chart.
%     - The damping ratio is estimated from the magnitude level using the
%       second-order resonance approximation.

clear; clc; close all;

%% 1. Project paths

script_path = fileparts(mfilename('fullpath'));
root_path   = fileparts(script_path);

figure_path = fullfile(root_path, 'FIGURES', 'PART 1A');
data_path   = fullfile(root_path, 'DATAS',   'PART 1A');

if ~exist(figure_path, 'dir')
    mkdir(figure_path);
end

if ~exist(data_path, 'dir')
    mkdir(data_path);
end

%% 2. Graphic defaults

set(groot, 'DefaultTextInterpreter', 'none');
set(groot, 'DefaultLegendInterpreter', 'none');
set(groot, 'DefaultAxesFontName',   'Courier New');
set(groot, 'DefaultTextFontName',   'Courier New');
set(groot, 'DefaultLegendFontName', 'Courier New');
set(groot, 'DefaultAxesFontWeight', 'bold');
set(groot, 'DefaultTextFontWeight', 'bold');

%% 3. Input data

% Supply pressures considered in the analysis.
Ps_bar = [50; 100; 150; 180; 210];
Ps_psi = Ps_bar * 14.5038;

% Reference frequency corresponding to -90 deg phase lag at 210 bar.
f90_210_Hz = 150;

% Normalized pressure-response scaling factors.
Fp_over_Fref = [0.50; 0.70; 0.85; 0.93; 1.00];

% Magnitude levels read from the 40% command amplitude curve.
A_dB = [ ...
     0.25; ...
     0.50; ...
     0.25; ...
    -0.25; ...
    -1.00  ...
];

% Static gain from the assignment data.
xv_max_m = 370e-6;
u_max_V  = 10;
k_v_m_per_V = xv_max_m / u_max_V;

%% 4. Identified servovalve parameters

% Frequency corresponding to -90 deg phase lag for each supply pressure.
f90_Hz = f90_210_Hz .* Fp_over_Fref;

% Natural frequency in rad/s.
omega_v_rad_s = 2*pi .* f90_Hz;

% Damping ratio estimated from the magnitude level.
zeta = 10.^(-A_dB/20) ./ 2;

ParameterTable = table( ...
    Ps_bar, ...
    Ps_psi, ...
    Fp_over_Fref, ...
    f90_Hz, ...
    omega_v_rad_s, ...
    A_dB, ...
    zeta, ...
    k_v_m_per_V * ones(size(Ps_bar)), ...
    'VariableNames', { ...
        'Ps_bar', ...
        'Ps_psi', ...
        'Fp_over_Fref', ...
        'f90_Hz', ...
        'omega_v_rad_s', ...
        'A_dB', ...
        'zeta', ...
        'k_v_m_per_V' ...
    } ...
);

disp(' ');
disp('Servo valve parameter table');
disp(ParameterTable);

%% 5. State-space models

nCases = numel(Ps_bar);

A_cell = cell(nCases,1);
B_cell = cell(nCases,1);
C_cell = cell(nCases,1);
D_cell = cell(nCases,1);
TF_cell = cell(nCases,1);

for i = 1:nCases

    omega_i = omega_v_rad_s(i);
    zeta_i  = zeta(i);

    A_cell{i} = [ ...
        0,          1; ...
       -omega_i^2, -2*zeta_i*omega_i ...
    ];

    B_cell{i} = [ ...
        0; ...
        omega_i^2*k_v_m_per_V ...
    ];

    C_cell{i} = [1 0];
    D_cell{i} = 0;

    TF_cell{i} = tf( ...
        omega_i^2*k_v_m_per_V, ...
        [1 2*zeta_i*omega_i omega_i^2] ...
    );

end

%% 6. Time-domain simulation settings

u_step_V = 0.5;
tspan_s  = [0 0.05];
x0       = [0; 0];

% The theoretical steady-state displacement follows directly from the
% static gain of the valve.
x_ss_m = k_v_m_per_V * u_step_V;

TimeResponses(nCases,1) = struct();
Metrics = zeros(nCases,3);

%% 7. Time-domain simulation

for i = 1:nCases

    A = A_cell{i};
    B = B_cell{i};

    ode_fun = @(t,x) A*x + B*u_step_V;
    [t_sol, x_sol] = ode15s(ode_fun, tspan_s, x0);

    xv_m  = x_sol(:,1);
    xv_um = xv_m * 1e6;

    [rise_time_s, settling_time_s, overshoot_percent] = ...
        transient_metrics(t_sol, xv_m, x_ss_m);

    Metrics(i,:) = [rise_time_s, settling_time_s, overshoot_percent];

    TimeResponses(i).Ps_bar = Ps_bar(i);
    TimeResponses(i).Ps_psi = Ps_psi(i);
    TimeResponses(i).f90_Hz = f90_Hz(i);
    TimeResponses(i).omega_v_rad_s = omega_v_rad_s(i);
    TimeResponses(i).zeta = zeta(i);
    TimeResponses(i).k_v_m_per_V = k_v_m_per_V;

    TimeResponses(i).A = A;
    TimeResponses(i).B = B;
    TimeResponses(i).C = C_cell{i};
    TimeResponses(i).D = D_cell{i};

    TimeResponses(i).t_s = t_sol;
    TimeResponses(i).xv_m = xv_m;
    TimeResponses(i).xv_um = xv_um;
    TimeResponses(i).x_ss_m = x_ss_m;

    TimeResponses(i).metrics.rise_time_s = rise_time_s;
    TimeResponses(i).metrics.settling_time_s = settling_time_s;
    TimeResponses(i).metrics.overshoot_percent = overshoot_percent;

end

%% 8. Time-domain metrics table

MetricsTable = table( ...
    Ps_bar, ...
    Metrics(:,1), ...
    Metrics(:,2), ...
    Metrics(:,3), ...
    'VariableNames', { ...
        'Ps_bar', ...
        'RiseTime_s', ...
        'SettlingTime_s', ...
        'Overshoot_percent' ...
    } ...
);

disp(' ');
disp('Time-response metrics');
disp(MetricsTable);

%% 9. Time-response plot

fig_time = figure('Color','w');
hold on;
box on;

for i = 1:nCases
    plot( ...
        TimeResponses(i).t_s, ...
        TimeResponses(i).xv_um, ...
        'LineWidth', 1.8, ...
        'DisplayName', sprintf('P_s = %d bar', Ps_bar(i)) ...
    );
end

xlabel('Time [s]');
ylabel('Spool displacement x_v [\mum]', 'Interpreter', 'tex');
title('Servo valve time response');
legend('Location', 'best', 'Interpreter', 'tex');

file_time_pdf = fullfile(figure_path, 'fig_1a_01_servo_valve_time_response.pdf');
exportgraphics(fig_time, file_time_pdf, 'ContentType', 'vector');

%% 10. Frequency-domain settings

f_Hz = logspace(-2, 3, 1200).';
w_rad_s = 2*pi*f_Hz;

FrequencyResponses(nCases,1) = struct();

%% 11. Frequency-domain analysis

for i = 1:nCases

    G_i = TF_cell{i};

    [mag_i, phase_i] = bode(G_i, w_rad_s);

    mag_abs_i = squeeze(mag_i);
    mag_norm_i = mag_abs_i ./ k_v_m_per_V;
    mag_dB_i = 20*log10(mag_norm_i);
    phase_deg_i = squeeze(phase_i);

    FrequencyResponses(i).Ps_bar = Ps_bar(i);
    FrequencyResponses(i).Ps_psi = Ps_psi(i);
    FrequencyResponses(i).A_dB_input = A_dB(i);
    FrequencyResponses(i).zeta = zeta(i);
    FrequencyResponses(i).f90_Hz = f90_Hz(i);
    FrequencyResponses(i).omega_v_rad_s = omega_v_rad_s(i);
    FrequencyResponses(i).k_v_m_per_V = k_v_m_per_V;

    FrequencyResponses(i).f_Hz = f_Hz;
    FrequencyResponses(i).w_rad_s = w_rad_s;
    FrequencyResponses(i).mag_abs = mag_abs_i;
    FrequencyResponses(i).mag_norm = mag_norm_i;
    FrequencyResponses(i).mag_dB = mag_dB_i;
    FrequencyResponses(i).phase_deg = phase_deg_i;

    FrequencyResponses(i).num = omega_v_rad_s(i)^2 * k_v_m_per_V;
    FrequencyResponses(i).den = [1 2*zeta(i)*omega_v_rad_s(i) omega_v_rad_s(i)^2];

end

%% 12. Frequency-response plot

fig_bode = figure('Color','w');
curve_colors = cell(nCases,1);

subplot(2,1,1);
hold on;
box on;

for i = 1:nCases
    h = semilogx( ...
        f_Hz, ...
        FrequencyResponses(i).mag_dB, ...
        'LineWidth', 1.8, ...
        'DisplayName', sprintf('P_s = %d bar', Ps_bar(i)) ...
    );
    curve_colors{i} = h.Color;
end

y_limits = ylim;

for i = 1:nCases
    xline( ...
        f90_Hz(i), ...
        '--', ...
        'Color', curve_colors{i}, ...
        'LineWidth', 1.1, ...
        'HandleVisibility', 'off' ...
    );
end

ylim(y_limits);
ylabel('Magnitude [dB]');
title('Servo valve frequency response');
legend('Location', 'best', 'Interpreter', 'tex');

subplot(2,1,2);
hold on;
box on;

for i = 1:nCases
    h = semilogx( ...
        f_Hz, ...
        FrequencyResponses(i).phase_deg, ...
        'LineWidth', 1.8, ...
        'DisplayName', sprintf('P_s = %d bar', Ps_bar(i)) ...
    );
    curve_colors{i} = h.Color;
end

y_limits = ylim;

for i = 1:nCases
    xline( ...
        f90_Hz(i), ...
        '--', ...
        'Color', curve_colors{i}, ...
        'LineWidth', 1.1, ...
        'HandleVisibility', 'off' ...
    );
end

ylim(y_limits);
xlabel('Frequency [Hz]');
ylabel('Phase [deg]');

file_bode_pdf = fullfile(figure_path, 'fig_1a_02_servo_valve_bode_response.pdf');
exportgraphics(fig_bode, file_bode_pdf, 'ContentType', 'vector');

%% 13. Small-damping illustrative frequency response

zeta_small = 0.01;
SmallDampingResponses(nCases,1) = struct();

for i = 1:nCases

    omega_i = omega_v_rad_s(i);

    G_small = tf( ...
        omega_i^2*k_v_m_per_V, ...
        [1 2*zeta_small*omega_i omega_i^2] ...
    );

    [mag_i, phase_i] = bode(G_small, w_rad_s);

    mag_abs_i = squeeze(mag_i);
    mag_norm_i = mag_abs_i ./ k_v_m_per_V;

    SmallDampingResponses(i).Ps_bar = Ps_bar(i);
    SmallDampingResponses(i).f90_Hz = f90_Hz(i);
    SmallDampingResponses(i).omega_v_rad_s = omega_i;
    SmallDampingResponses(i).zeta = zeta_small;
    SmallDampingResponses(i).f_Hz = f_Hz;
    SmallDampingResponses(i).w_rad_s = w_rad_s;
    SmallDampingResponses(i).mag_abs = mag_abs_i;
    SmallDampingResponses(i).mag_norm = mag_norm_i;
    SmallDampingResponses(i).mag_dB = 20*log10(mag_norm_i);
    SmallDampingResponses(i).phase_deg = squeeze(phase_i);

end

fig_bode_small = figure('Color','w');
curve_colors_small = cell(nCases,1);

subplot(2,1,1);
hold on;
box on;

for i = 1:nCases
    h = semilogx( ...
        f_Hz, ...
        SmallDampingResponses(i).mag_dB, ...
        'LineWidth', 1.8, ...
        'DisplayName', sprintf('P_s = %d bar', Ps_bar(i)) ...
    );
    curve_colors_small{i} = h.Color;
end

y_limits = ylim;

for i = 1:nCases
    xline( ...
        f90_Hz(i), ...
        '--', ...
        'Color', curve_colors_small{i}, ...
        'LineWidth', 1.1, ...
        'HandleVisibility', 'off' ...
    );
end

ylim(y_limits);
ylabel('Magnitude [dB]');
title(sprintf('Servo valve frequency response with small damping (\\zeta = %.2f)', zeta_small), 'Interpreter', 'tex');
legend('Location', 'best', 'Interpreter', 'tex');

subplot(2,1,2);
hold on;
box on;

for i = 1:nCases
    h = semilogx( ...
        f_Hz, ...
        SmallDampingResponses(i).phase_deg, ...
        'LineWidth', 1.8, ...
        'DisplayName', sprintf('P_s = %d bar', Ps_bar(i)) ...
    );
    curve_colors_small{i} = h.Color;
end

y_limits = ylim;

for i = 1:nCases
    xline( ...
        f90_Hz(i), ...
        '--', ...
        'Color', curve_colors_small{i}, ...
        'LineWidth', 1.1, ...
        'HandleVisibility', 'off' ...
    );
end

ylim(y_limits);
xlabel('Frequency [Hz]');
ylabel('Phase [deg]');

file_bode_small_pdf = fullfile(figure_path, 'fig_1a_03_servo_valve_bode_small_damping.pdf');
exportgraphics(fig_bode_small, file_bode_small_pdf, 'ContentType', 'vector');

%% 14. Table export

parameter_table_file = fullfile(data_path, 'part1a_parameter_table.csv');
metrics_table_file   = fullfile(data_path, 'part1a_time_response_metrics.csv');

writetable(ParameterTable, parameter_table_file);
writetable(MetricsTable, metrics_table_file);

%% 15. Data structure

servo_params = struct();
servo_params.Ps_bar = Ps_bar;
servo_params.Ps_psi = Ps_psi;
servo_params.Fp_over_Fref = Fp_over_Fref;
servo_params.f90_210_Hz = f90_210_Hz;
servo_params.f90_Hz = f90_Hz;
servo_params.omega_v_rad_s = omega_v_rad_s;
servo_params.A_dB = A_dB;
servo_params.zeta = zeta;
servo_params.xv_max_m = xv_max_m;
servo_params.u_max_V = u_max_V;
servo_params.k_v_m_per_V = k_v_m_per_V;

part1a_data = struct();
part1a_data.project_name = 'REPORT 2 - PART I(a)';
part1a_data.author = 'Giulio La Sala';
part1a_data.description = 'Servo valve parameter identification, time response, transient metrics, and frequency response';
part1a_data.date_created = datestr(now, 'yyyy-mm-dd HH:MM:SS');

part1a_data.paths = struct();
part1a_data.paths.script_path = script_path;
part1a_data.paths.root_path = root_path;
part1a_data.paths.figure_path = figure_path;
part1a_data.paths.data_path = data_path;
part1a_data.paths.time_response_pdf = file_time_pdf;
part1a_data.paths.bode_response_pdf = file_bode_pdf;
part1a_data.paths.bode_small_damping_pdf = file_bode_small_pdf;
part1a_data.paths.parameter_table_csv = parameter_table_file;
part1a_data.paths.metrics_table_csv = metrics_table_file;

part1a_data.inputs = struct();
part1a_data.inputs.Ps_bar = Ps_bar;
part1a_data.inputs.Ps_psi = Ps_psi;
part1a_data.inputs.Fp_over_Fref = Fp_over_Fref;
part1a_data.inputs.f90_210_Hz = f90_210_Hz;
part1a_data.inputs.A_dB = A_dB;
part1a_data.inputs.xv_max_m = xv_max_m;
part1a_data.inputs.u_max_V = u_max_V;
part1a_data.inputs.u_step_V = u_step_V;
part1a_data.inputs.tspan_s = tspan_s;
part1a_data.inputs.x0 = x0;
part1a_data.inputs.frequency_vector_Hz = f_Hz;

part1a_data.parameters = servo_params;

part1a_data.state_space = struct();
part1a_data.state_space.A_cell = A_cell;
part1a_data.state_space.B_cell = B_cell;
part1a_data.state_space.C_cell = C_cell;
part1a_data.state_space.D_cell = D_cell;
part1a_data.state_space.TF_cell = TF_cell;

part1a_data.tables = struct();
part1a_data.tables.ParameterTable = ParameterTable;
part1a_data.tables.MetricsTable = MetricsTable;

part1a_data.time_domain = struct();
part1a_data.time_domain.responses = TimeResponses;
part1a_data.time_domain.metrics = Metrics;
part1a_data.time_domain.metric_names = {'RiseTime_s', 'SettlingTime_s', 'Overshoot_percent'};
part1a_data.time_domain.x_ss_m = x_ss_m;

part1a_data.frequency_domain = struct();
part1a_data.frequency_domain.responses = FrequencyResponses;
part1a_data.frequency_domain.small_damping_responses = SmallDampingResponses;
part1a_data.frequency_domain.zeta_small = zeta_small;
part1a_data.frequency_domain.f_Hz = f_Hz;
part1a_data.frequency_domain.w_rad_s = w_rad_s;

%% 16. MAT-file export

mat_file = fullfile(data_path, 'part1a_servo_valve_results.mat');
save(mat_file, 'part1a_data');

disp(' ');
disp('Data saved');
fprintf('MAT-file: %s\n', mat_file);
fprintf('Parameter table: %s\n', parameter_table_file);
fprintf('Metrics table: %s\n', metrics_table_file);
fprintf('Time-response figure: %s\n', file_time_pdf);
fprintf('Bode figure: %s\n', file_bode_pdf);
fprintf('Small-damping Bode figure: %s\n', file_bode_small_pdf);

%% Local function: transient metrics

function [rise_time_s, settling_time_s, overshoot_percent] = ...
    transient_metrics(t_s, y, y_ss)
%TRANSIENT_METRICS Compute rise time, settling time, and overshoot.
%
% The rise time is evaluated between 10% and 90% of the steady-state value.
% The settling time is the first time after which the response remains inside
% a 2% band around the steady-state value. The overshoot is expressed as a
% percentage of the steady-state value.

    if abs(y_ss) < eps
        rise_time_s = NaN;
        settling_time_s = NaN;
        overshoot_percent = NaN;
        return;
    end

    y10 = 0.10 * y_ss;
    y90 = 0.90 * y_ss;

    if y_ss > 0
        idx10 = find(y >= y10, 1, 'first');
        idx90 = find(y >= y90, 1, 'first');
    else
        idx10 = find(y <= y10, 1, 'first');
        idx90 = find(y <= y90, 1, 'first');
    end

    if ~isempty(idx10) && ~isempty(idx90)
        rise_time_s = t_s(idx90) - t_s(idx10);
    else
        rise_time_s = NaN;
    end

    if y_ss > 0
        y_peak = max(y);
        overshoot_percent = max(0, (y_peak - y_ss)/y_ss * 100);
    else
        y_peak = min(y);
        overshoot_percent = max(0, (y_ss - y_peak)/abs(y_ss) * 100);
    end

    tolerance = 0.02 * abs(y_ss);
    outside_band = abs(y - y_ss) > tolerance;
    idx_last_outside = find(outside_band, 1, 'last');

    if isempty(idx_last_outside)
        settling_time_s = 0;
    elseif idx_last_outside < numel(t_s)
        settling_time_s = t_s(idx_last_outside + 1);
    else
        settling_time_s = NaN;
    end

end
