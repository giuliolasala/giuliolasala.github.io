%% REPORT 2 - PART I(b)
% Open-Loop Dynamics and Pole-Placement Control of MOOG 79 Series Valves
%
% Author: Giulio La Sala
%
% The script builds second-order state-space models for selected MOOG 79 
% Series servovalves, simulates their open-loop step responses, identifies 
% the critical cases in terms of rise time and overshoot, and designs 
% pole-placement controllers to improve the selected dynamic responses.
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
% Feedback law:
%
%     u = GAIN_ref*u_ref - G*x
%
% Closed-loop model:
%
%     x_dot = (A - B*G)*x + B*GAIN_ref*u_ref
%
% Cases:
%     - 79-1XXX Standard / High Response
%     - 79-2XXX Standard / High Response
%     - 10% and 100% spool travel
%
% Main outputs:
%     1. Open-loop parameter table
%     2. Open-loop time-response metrics
%     3. Open-loop step-response figures
%     4. Open-loop frequency-response and pole-map figures
%     5. Pole-placement controller for rise-time reduction
%     6. Pole-placement controller for overshoot reduction
%     7. Final open-loop versus closed-loop comparison figure
%     8. MAT-file containing all numerical results
%     9. CSV files containing the main tables

clear; clc; close all;

%% 1. Project paths

script_path = fileparts(mfilename('fullpath'));
root_path   = fileparts(script_path);

figure_path = fullfile(root_path, 'FIGURES', 'PART 1B');
data_path   = fullfile(root_path, 'DATAS',   'PART 1B');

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

%% 3. Input data from the MOOG 79 catalogue

% The dynamic values are obtained by graphical reading of the MOOG 79 Series
% catalogue curves for Standard and High Response configurations.

case_name = {
    '79-1XXX Standard - 10%';
    '79-1XXX Standard - 100%';
    '79-1XXX High - 10%';
    '79-1XXX High - 100%';
    '79-2XXX Standard - 10%';
    '79-2XXX Standard - 100%';
    '79-2XXX High - 10%';
    '79-2XXX High - 100%'
};

case_label = {
    '79-1XXX Std 10%';
    '79-1XXX Std 100%';
    '79-1XXX High 10%';
    '79-1XXX High 100%';
    '79-2XXX Std 10%';
    '79-2XXX Std 100%';
    '79-2XXX High 10%';
    '79-2XXX High 100%'
};

family = {
    '79-1XXX'; '79-1XXX'; '79-1XXX'; '79-1XXX';
    '79-2XXX'; '79-2XXX'; '79-2XXX'; '79-2XXX'
};

response_type = {
    'Standard'; 'Standard'; 'High'; 'High';
    'Standard'; 'Standard'; 'High'; 'High'
};

spool_travel = {
    '10%'; '100%'; '10%'; '100%';
    '10%'; '100%'; '10%'; '100%'
};

% Frequency corresponding to -90 deg phase lag.
f90_Hz = [
     60;
     52;
     90;
     95;
     70;
     62;
    100;
    115
];

% Magnitude levels read from the catalogue curves.
A_dB = [
    +0.5;
    +1.0;
    +2.5;
    +1.0;
    +1.0;
    +0.5;
    +1.75;
    -2.0
];

nCases = numel(f90_Hz);

%% 4. Model parameters

omega_v_rad_s = 2*pi*f90_Hz;
zeta = 10.^(-A_dB/20) ./ 2;

u_max_V = 10;

% Main spool stroke values from the MOOG 79 catalogue.
xv_max_79_1_m = 0.075 * 0.0254;
xv_max_79_2_m = 0.130 * 0.0254;

xv_max_m = zeros(nCases,1);
k_v_m_per_V = zeros(nCases,1);

for i = 1:nCases

    if strcmp(family{i}, '79-1XXX')
        xv_max_m(i) = xv_max_79_1_m;
    elseif strcmp(family{i}, '79-2XXX')
        xv_max_m(i) = xv_max_79_2_m;
    else
        error('Unknown valve family: %s', family{i});
    end

    k_v_m_per_V(i) = xv_max_m(i) / u_max_V;

end

%% 5. Open-loop parameter table

ParamTable = table( ...
    case_name, ...
    family, ...
    response_type, ...
    spool_travel, ...
    f90_Hz, ...
    omega_v_rad_s, ...
    A_dB, ...
    zeta, ...
    xv_max_m, ...
    k_v_m_per_V, ...
    'VariableNames', { ...
        'Case', ...
        'Family', ...
        'ResponseType', ...
        'SpoolTravel', ...
        'f90_Hz', ...
        'omega_v_rad_s', ...
        'A_dB', ...
        'zeta', ...
        'xv_max_m', ...
        'k_v_m_per_V' ...
    } ...
);

disp(' ');
disp('Open-loop parameter table');
disp(ParamTable);

%% 6. Open-loop state-space models

A_cell = cell(nCases,1);
B_cell = cell(nCases,1);
C_cell = cell(nCases,1);
D_cell = cell(nCases,1);
SS_cell = cell(nCases,1);
TF_cell = cell(nCases,1);

for i = 1:nCases

    omega_i = omega_v_rad_s(i);
    zeta_i  = zeta(i);
    k_i     = k_v_m_per_V(i);

    A_cell{i} = [ ...
        0,          1; ...
       -omega_i^2, -2*zeta_i*omega_i ...
    ];

    B_cell{i} = [ ...
        0; ...
        omega_i^2*k_i ...
    ];

    C_cell{i} = [1 0];
    D_cell{i} = 0;

    SS_cell{i} = ss(A_cell{i}, B_cell{i}, C_cell{i}, D_cell{i});
    TF_cell{i} = tf(SS_cell{i});

end

%% 7. Open-loop step-response settings

u_step_V = 0.5;
x0 = [0; 0];
tspan_s = [0 0.05];

TimeResponses(nCases,1) = struct();

% Metrics: rise time, settling time, overshoot, steady-state value.
Metrics = zeros(nCases,4);

%% 8. Open-loop step-response simulation

for i = 1:nCases

    A = A_cell{i};
    B = B_cell{i};

    ode_fun = @(t,x) A*x + B*u_step_V;
    [t_sol, x_sol] = ode15s(ode_fun, tspan_s, x0);

    xv_m = x_sol(:,1);
    x_ss_theoretical_m = k_v_m_per_V(i) * u_step_V;

    [rise_time_s, settling_time_s, overshoot_percent] = ...
        transient_metrics(t_sol, xv_m, x_ss_theoretical_m);

    steady_state_m = xv_m(end);

    Metrics(i,:) = [ ...
        rise_time_s, ...
        settling_time_s, ...
        overshoot_percent, ...
        steady_state_m ...
    ];

    TimeResponses(i).case_name = case_name{i};
    TimeResponses(i).case_label = case_label{i};
    TimeResponses(i).family = family{i};
    TimeResponses(i).response_type = response_type{i};
    TimeResponses(i).spool_travel = spool_travel{i};

    TimeResponses(i).f90_Hz = f90_Hz(i);
    TimeResponses(i).omega_v_rad_s = omega_v_rad_s(i);
    TimeResponses(i).A_dB = A_dB(i);
    TimeResponses(i).zeta = zeta(i);
    TimeResponses(i).k_v_m_per_V = k_v_m_per_V(i);
    TimeResponses(i).xv_max_m = xv_max_m(i);

    TimeResponses(i).A = A;
    TimeResponses(i).B = B;
    TimeResponses(i).C = C_cell{i};
    TimeResponses(i).D = D_cell{i};

    TimeResponses(i).t_s = t_sol;
    TimeResponses(i).xv_m = xv_m;
    TimeResponses(i).xv_um = xv_m * 1e6;
    TimeResponses(i).x_ss_theoretical_m = x_ss_theoretical_m;

    TimeResponses(i).metrics.rise_time_s = rise_time_s;
    TimeResponses(i).metrics.settling_time_s = settling_time_s;
    TimeResponses(i).metrics.overshoot_percent = overshoot_percent;
    TimeResponses(i).metrics.steady_state_m = steady_state_m;

end

%% 9. Open-loop metrics table and critical-case selection

MetricsTable = table( ...
    case_name, ...
    Metrics(:,1), ...
    Metrics(:,2), ...
    Metrics(:,3), ...
    Metrics(:,4), ...
    'VariableNames', { ...
        'Case', ...
        'RiseTime_s', ...
        'SettlingTime_s', ...
        'Overshoot_percent', ...
        'SteadyState_m' ...
    } ...
);

disp(' ');
disp('Open-loop step-response metrics');
disp(MetricsTable);

[~, idx_slowest] = max(Metrics(:,1));
[~, idx_maxOS] = max(Metrics(:,3));

SlowestCase = MetricsTable(idx_slowest,:);
HighestOSCase = MetricsTable(idx_maxOS,:);

disp(' ');
disp('Slowest open-loop case');
disp(SlowestCase);

disp(' ');
disp('Highest-overshoot open-loop case');
disp(HighestOSCase);

%% 10. Open-loop step-response plot

fig_step = figure('Color','w');
hold on;
box on;

for i = 1:nCases
    plot( ...
        TimeResponses(i).t_s, ...
        TimeResponses(i).xv_um, ...
        'LineWidth', 1.4, ...
        'DisplayName', case_label{i} ...
    );
end

xlabel('Time [s]');
ylabel('Spool displacement x_v [\mum]', 'Interpreter','tex');
title('Open-loop step response of MOOG 79 Series servo valves');
legend('Location','northeast', 'Interpreter', 'tex');

file_step_pdf = fullfile(figure_path, 'fig_1b_01_open_loop_step_responses_8cases.pdf');
exportgraphics(fig_step, file_step_pdf, 'ContentType','vector');

%% 11. Open-loop performance metrics plot

fig_metrics = figure('Color','w');
case_colors = lines(nCases);

metric_titles = {
    'Rise time [s]';
    'Settling time [s]';
    'Overshoot [%]'
};

metric_data = {
    Metrics(:,1);
    Metrics(:,2);
    Metrics(:,3)
};

for k = 1:3

    subplot(3,1,k);
    hold on;
    box on;

    for i = 1:nCases
        bar( ...
            i, ...
            metric_data{k}(i), ...
            'FaceColor', case_colors(i,:), ...
            'EdgeColor', 'k', ...
            'BarWidth', 0.75 ...
        );
    end

    ylabel(metric_titles{k});
    xlim([0.3 nCases+0.7]);
    set(gca, 'XTick', 1:nCases, 'XTickLabel', []);

end

sgtitle('Open-loop performance comparison');

lgd_metrics = legend( ...
    case_label, ...
    'Orientation','horizontal', ...
    'Location','southoutside', ...
    'NumColumns',4, ...
    'Interpreter', 'tex' ...
);
lgd_metrics.Box = 'on';

file_metrics_pdf = fullfile(figure_path, 'fig_1b_02_open_loop_metrics_comparison.pdf');
exportgraphics(fig_metrics, file_metrics_pdf, 'ContentType','vector');

%% 12. Open-loop frequency-response settings

f_Hz = logspace(0, 3, 1000).';
w_rad_s = 2*pi*f_Hz;

FrequencyResponses(nCases,1) = struct();

%% 13. Open-loop frequency-response computation

for i = 1:nCases

    [mag_i, phase_i] = bode(SS_cell{i}, w_rad_s);

    mag_abs_i = squeeze(mag_i);
    mag_norm_i = mag_abs_i ./ k_v_m_per_V(i);
    mag_dB_i = 20*log10(mag_norm_i);
    phase_deg_i = squeeze(phase_i);

    FrequencyResponses(i).case_name = case_name{i};
    FrequencyResponses(i).case_label = case_label{i};
    FrequencyResponses(i).family = family{i};
    FrequencyResponses(i).response_type = response_type{i};
    FrequencyResponses(i).spool_travel = spool_travel{i};

    FrequencyResponses(i).f_Hz = f_Hz;
    FrequencyResponses(i).w_rad_s = w_rad_s;
    FrequencyResponses(i).mag_abs = mag_abs_i;
    FrequencyResponses(i).mag_norm = mag_norm_i;
    FrequencyResponses(i).mag_dB = mag_dB_i;
    FrequencyResponses(i).phase_deg = phase_deg_i;

end

%% 14. Open-loop frequency-response plot

fig_bode = figure('Color','w');
curve_colors = cell(nCases,1);

subplot(2,1,1);
hold on;
box on;

for i = 1:nCases
    h = semilogx( ...
        f_Hz, ...
        FrequencyResponses(i).mag_dB, ...
        'LineWidth', 1.4, ...
        'DisplayName', case_label{i} ...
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
        'HandleVisibility','off' ...
    );
end

ylim(y_limits);
ylabel('Magnitude [dB]');
title('Open-loop frequency response of MOOG 79 Series servo valves');

subplot(2,1,2);
hold on;
box on;

for i = 1:nCases
    h = semilogx( ...
        f_Hz, ...
        FrequencyResponses(i).phase_deg, ...
        'LineWidth', 1.4, ...
        'DisplayName', case_label{i} ...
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
        'HandleVisibility','off' ...
    );
end

ylim(y_limits);
xlabel('Frequency [Hz]');
ylabel('Phase [deg]');

lgd_bode = legend( ...
    case_label, ...
    'Orientation','horizontal', ...
    'Location','southoutside', ...
    'NumColumns',4, ...
    'Interpreter', 'tex' ...
);
lgd_bode.Box = 'on';

file_bode_pdf = fullfile(figure_path, 'fig_1b_03_open_loop_bode_8cases.pdf');
exportgraphics(fig_bode, file_bode_pdf, 'ContentType','vector');

%% 15. Open-loop pole-map plot

fig_poles = figure('Color','w');
hold on;
box on;

for i = 1:nCases

    lambda_i = eig(A_cell{i});

    plot( ...
        real(lambda_i), ...
        imag(lambda_i)/(2*pi), ...
        'o', ...
        'Color', case_colors(i,:), ...
        'MarkerSize', 7, ...
        'LineWidth', 1.5, ...
        'DisplayName', case_label{i} ...
    );

end

xline(0, 'b--', 'LineWidth', 1.2, 'HandleVisibility','off');
yline(0, 'b--', 'LineWidth', 1.2, 'HandleVisibility','off');

xlabel('Real part of \lambda_i [rad/s]', 'Interpreter', 'tex');
ylabel('Imaginary part of \lambda_i [Hz]', 'Interpreter', 'tex');
title('Open-loop pole map of MOOG 79 Series servo valves');

lgd_poles = legend( ...
    case_label, ...
    'Orientation','horizontal', ...
    'Location','southoutside', ...
    'NumColumns',4, ...
    'Interpreter', 'tex' ...
);
lgd_poles.Box = 'on';

file_poles_pdf = fullfile(figure_path, 'fig_1b_04_open_loop_poles_8cases.pdf');
exportgraphics(fig_poles, file_poles_pdf, 'ContentType','vector');

%% 16. Controller design for rise-time reduction

idx_case = idx_slowest;
case_selected = case_name{idx_case};

A_ol = A_cell{idx_case};
B_ol = B_cell{idx_case};
C_ol = C_cell{idx_case};
D_ol = D_cell{idx_case};

u_ref_V = 0.5;
x0_cl = [0; 0];
tspan_cl_s = [0 0.05];

ode_ol = @(t,x) A_ol*x + B_ol*u_ref_V;
[t_ol, x_ol] = ode15s(ode_ol, tspan_cl_s, x0_cl);
xv_ol = x_ol(:,1);

x_ss_ol = -C_ol * (A_ol \ B_ol) * u_ref_V;
x_ss_target = x_ss_ol;

[rise_ol, settle_ol, overshoot_ol] = ...
    transient_metrics(t_ol, xv_ol, x_ss_ol);

lambda_ol = eig(A_ol);
omega_ol = abs(lambda_ol(1));
zeta_ol = -real(lambda_ol(1)) / omega_ol;

% The controller increases the natural frequency and imposes a moderate
% damping ratio to reduce rise time.
alpha_wn = 1.5;
wn_des = alpha_wn * omega_ol;
zeta_des = max(zeta_ol, 0.65);
p_des = desired_poles(wn_des, zeta_des);

G_rise = place(A_ol, B_ol, p_des);
A_cl = A_ol - B_ol*G_rise;
lambda_cl = eig(A_cl);

% Reference gain used to preserve the open-loop steady-state displacement.
Kdc_ol = -C_ol * (A_ol \ B_ol);
Kdc_cl = -C_ol * (A_cl \ B_ol);
GAIN_ref = Kdc_ol / Kdc_cl;

ode_cl = @(t,x) A_cl*x + B_ol*(GAIN_ref*u_ref_V);
[t_cl, x_cl] = ode15s(ode_cl, tspan_cl_s, x0_cl);

xv_cl = x_cl(:,1);
x_ss_cl = -C_ol * (A_cl \ B_ol) * (GAIN_ref*u_ref_V);

[rise_cl, settle_cl, overshoot_cl] = ...
    transient_metrics(t_cl, xv_cl, x_ss_cl);

u_cl = GAIN_ref*u_ref_V - (G_rise*x_cl.').';
u_cl_min = min(u_cl);
u_cl_max = max(u_cl);

ss_error_cl = abs(x_ss_cl - x_ss_target);
ss_error_cl_pct = ss_error_cl / abs(x_ss_target) * 100;
rise_reduction_pct = 100*(rise_ol - rise_cl)/rise_ol;

RiseController = struct();
RiseController.case_name = case_selected;
RiseController.idx_case = idx_case;
RiseController.A_ol = A_ol;
RiseController.B_ol = B_ol;
RiseController.C_ol = C_ol;
RiseController.D_ol = D_ol;
RiseController.lambda_ol = lambda_ol;
RiseController.t_ol_s = t_ol;
RiseController.x_ol = x_ol;
RiseController.xv_ol_m = xv_ol;
RiseController.x_ss_ol_m = x_ss_ol;
RiseController.rise_ol_s = rise_ol;
RiseController.settle_ol_s = settle_ol;
RiseController.overshoot_ol_percent = overshoot_ol;
RiseController.G = G_rise;
RiseController.g1 = G_rise(1);
RiseController.g2 = G_rise(2);
RiseController.GAIN_ref = GAIN_ref;
RiseController.A_cl = A_cl;
RiseController.lambda_cl = lambda_cl;
RiseController.t_cl_s = t_cl;
RiseController.x_cl = x_cl;
RiseController.xv_cl_m = xv_cl;
RiseController.x_ss_cl_m = x_ss_cl;
RiseController.rise_cl_s = rise_cl;
RiseController.settle_cl_s = settle_cl;
RiseController.overshoot_cl_percent = overshoot_cl;
RiseController.ss_error_cl_m = ss_error_cl;
RiseController.ss_error_cl_percent = ss_error_cl_pct;
RiseController.rise_reduction_percent = rise_reduction_pct;
RiseController.wn_des_rad_s = wn_des;
RiseController.zeta_des = zeta_des;
RiseController.p_des = p_des;
RiseController.u_cl_min_V = u_cl_min;
RiseController.u_cl_max_V = u_cl_max;

if max(abs(u_cl)) > u_max_V
    warning('Rise-time controller command exceeds the nominal +/- %.1f V valve limit.', u_max_V);
end

disp(' ');
disp('Selected controller for rise-time reduction');
fprintf('Selected case: %s\n', RiseController.case_name);
fprintf('g1 = %.6e V/m\n', RiseController.g1);
fprintf('g2 = %.6e V/(m/s)\n', RiseController.g2);
fprintf('GAIN_ref = %.6f\n', RiseController.GAIN_ref);
fprintf('Open-loop rise time       = %.6f s\n', RiseController.rise_ol_s);
fprintf('Closed-loop rise time     = %.6f s\n', RiseController.rise_cl_s);
fprintf('Open-loop settling time   = %.6f s\n', RiseController.settle_ol_s);
fprintf('Closed-loop settling time = %.6f s\n', RiseController.settle_cl_s);
fprintf('Open-loop overshoot       = %.3f %%\n', RiseController.overshoot_ol_percent);
fprintf('Closed-loop overshoot     = %.3f %%\n', RiseController.overshoot_cl_percent);
fprintf('Steady-state error        = %.6e m\n', RiseController.ss_error_cl_m);
fprintf('Rise-time reduction       = %.2f %%\n', RiseController.rise_reduction_percent);
fprintf('Closed-loop command min   = %.6f V\n', RiseController.u_cl_min_V);
fprintf('Closed-loop command max   = %.6f V\n', RiseController.u_cl_max_V);

%% 17. Plots for rise-time controller

RiseControllerFiles = plot_controller_results( ...
    RiseController.t_ol_s, ...
    RiseController.xv_ol_m, ...
    RiseController.t_cl_s, ...
    RiseController.xv_cl_m, ...
    RiseController.x_ss_ol_m, ...
    RiseController.lambda_ol, ...
    RiseController.lambda_cl, ...
    RiseController.case_name, ...
    figure_path, ...
    'rise_time' ...
);

RiseGainSweepFile = plot_gain_sweep( ...
    RiseController.A_ol, ...
    RiseController.B_ol, ...
    RiseController.lambda_ol, ...
    RiseController.lambda_cl, ...
    RiseController.g1, ...
    RiseController.g2, ...
    figure_path, ...
    'fig_1b_07_gain_effect_rise_time.pdf' ...
);

RiseController.figure_files = RiseControllerFiles;
RiseController.figure_files.gain_sweep = RiseGainSweepFile;

%% 18. Controller design for overshoot reduction

idx_case = idx_maxOS;
case_selected = case_name{idx_case};

A_ol = A_cell{idx_case};
B_ol = B_cell{idx_case};
C_ol = C_cell{idx_case};
D_ol = D_cell{idx_case};

ode_ol = @(t,x) A_ol*x + B_ol*u_ref_V;
[t_ol, x_ol] = ode15s(ode_ol, tspan_cl_s, x0_cl);
xv_ol = x_ol(:,1);

x_ss_ol = -C_ol * (A_ol \ B_ol) * u_ref_V;
x_ss_target = x_ss_ol;

[rise_ol, settle_ol, overshoot_ol] = ...
    transient_metrics(t_ol, xv_ol, x_ss_ol);

lambda_ol = eig(A_ol);
omega_ol = abs(lambda_ol(1));

% The controller preserves the natural frequency while increasing the
% damping ratio to reduce overshoot.
alpha_wn = 1.0;
wn_des = alpha_wn * omega_ol;
zeta_des = 0.85;
p_des = desired_poles(wn_des, zeta_des);

G_os = place(A_ol, B_ol, p_des);
A_cl = A_ol - B_ol*G_os;
lambda_cl = eig(A_cl);

Kdc_ol = -C_ol * (A_ol \ B_ol);
Kdc_cl = -C_ol * (A_cl \ B_ol);
GAIN_ref = Kdc_ol / Kdc_cl;

ode_cl = @(t,x) A_cl*x + B_ol*(GAIN_ref*u_ref_V);
[t_cl, x_cl] = ode15s(ode_cl, tspan_cl_s, x0_cl);

xv_cl = x_cl(:,1);
x_ss_cl = -C_ol * (A_cl \ B_ol) * (GAIN_ref*u_ref_V);

[rise_cl, settle_cl, overshoot_cl] = ...
    transient_metrics(t_cl, xv_cl, x_ss_cl);

u_cl = GAIN_ref*u_ref_V - (G_os*x_cl.').';
u_cl_min = min(u_cl);
u_cl_max = max(u_cl);

ss_error_cl = abs(x_ss_cl - x_ss_target);
ss_error_cl_pct = ss_error_cl / abs(x_ss_target) * 100;
overshoot_reduction_pct = 100*(overshoot_ol - overshoot_cl)/overshoot_ol;

OvershootController = struct();
OvershootController.case_name = case_selected;
OvershootController.idx_case = idx_case;
OvershootController.A_ol = A_ol;
OvershootController.B_ol = B_ol;
OvershootController.C_ol = C_ol;
OvershootController.D_ol = D_ol;
OvershootController.lambda_ol = lambda_ol;
OvershootController.t_ol_s = t_ol;
OvershootController.x_ol = x_ol;
OvershootController.xv_ol_m = xv_ol;
OvershootController.x_ss_ol_m = x_ss_ol;
OvershootController.rise_ol_s = rise_ol;
OvershootController.settle_ol_s = settle_ol;
OvershootController.overshoot_ol_percent = overshoot_ol;
OvershootController.G = G_os;
OvershootController.g1 = G_os(1);
OvershootController.g2 = G_os(2);
OvershootController.GAIN_ref = GAIN_ref;
OvershootController.A_cl = A_cl;
OvershootController.lambda_cl = lambda_cl;
OvershootController.t_cl_s = t_cl;
OvershootController.x_cl = x_cl;
OvershootController.xv_cl_m = xv_cl;
OvershootController.x_ss_cl_m = x_ss_cl;
OvershootController.rise_cl_s = rise_cl;
OvershootController.settle_cl_s = settle_cl;
OvershootController.overshoot_cl_percent = overshoot_cl;
OvershootController.ss_error_cl_m = ss_error_cl;
OvershootController.ss_error_cl_percent = ss_error_cl_pct;
OvershootController.overshoot_reduction_percent = overshoot_reduction_pct;
OvershootController.wn_des_rad_s = wn_des;
OvershootController.zeta_des = zeta_des;
OvershootController.p_des = p_des;
OvershootController.u_cl_min_V = u_cl_min;
OvershootController.u_cl_max_V = u_cl_max;

if max(abs(u_cl)) > u_max_V
    warning('Overshoot controller command exceeds the nominal +/- %.1f V valve limit.', u_max_V);
end

disp(' ');
disp('Selected controller for overshoot reduction');
fprintf('Selected case: %s\n', OvershootController.case_name);
fprintf('g1 = %.6e V/m\n', OvershootController.g1);
fprintf('g2 = %.6e V/(m/s)\n', OvershootController.g2);
fprintf('GAIN_ref = %.6f\n', OvershootController.GAIN_ref);
fprintf('Open-loop rise time       = %.6f s\n', OvershootController.rise_ol_s);
fprintf('Closed-loop rise time     = %.6f s\n', OvershootController.rise_cl_s);
fprintf('Open-loop settling time   = %.6f s\n', OvershootController.settle_ol_s);
fprintf('Closed-loop settling time = %.6f s\n', OvershootController.settle_cl_s);
fprintf('Open-loop overshoot       = %.3f %%\n', OvershootController.overshoot_ol_percent);
fprintf('Closed-loop overshoot     = %.3f %%\n', OvershootController.overshoot_cl_percent);
fprintf('Steady-state error        = %.6e m\n', OvershootController.ss_error_cl_m);
fprintf('Overshoot reduction       = %.2f %%\n', OvershootController.overshoot_reduction_percent);
fprintf('Closed-loop command min   = %.6f V\n', OvershootController.u_cl_min_V);
fprintf('Closed-loop command max   = %.6f V\n', OvershootController.u_cl_max_V);

%% 19. Plots for overshoot controller

OvershootControllerFiles = plot_controller_results( ...
    OvershootController.t_ol_s, ...
    OvershootController.xv_ol_m, ...
    OvershootController.t_cl_s, ...
    OvershootController.xv_cl_m, ...
    OvershootController.x_ss_ol_m, ...
    OvershootController.lambda_ol, ...
    OvershootController.lambda_cl, ...
    OvershootController.case_name, ...
    figure_path, ...
    'overshoot' ...
);

OvershootGainSweepFile = plot_gain_sweep( ...
    OvershootController.A_ol, ...
    OvershootController.B_ol, ...
    OvershootController.lambda_ol, ...
    OvershootController.lambda_cl, ...
    OvershootController.g1, ...
    OvershootController.g2, ...
    figure_path, ...
    'fig_1b_10_gain_effect_overshoot.pdf' ...
);

OvershootController.figure_files = OvershootControllerFiles;
OvershootController.figure_files.gain_sweep = OvershootGainSweepFile;

%% 20. Pole and eigenvalue interpretation

print_pole_information( ...
    'Rise-time reduction controller', ...
    RiseController.case_name, ...
    RiseController.lambda_ol, ...
    RiseController.lambda_cl ...
);

print_pole_information( ...
    'Overshoot reduction controller', ...
    OvershootController.case_name, ...
    OvershootController.lambda_ol, ...
    OvershootController.lambda_cl ...
);

%% 21. Improvement quantification

rise_reduction_pct_1 = ...
    100 * (RiseController.rise_ol_s - RiseController.rise_cl_s) / RiseController.rise_ol_s;

overshoot_change_pct_1 = ...
    100 * (RiseController.overshoot_cl_percent - RiseController.overshoot_ol_percent) / RiseController.overshoot_ol_percent;

settling_change_pct_1 = ...
    100 * (RiseController.settle_cl_s - RiseController.settle_ol_s) / RiseController.settle_ol_s;

rise_change_pct_2 = ...
    100 * (OvershootController.rise_cl_s - OvershootController.rise_ol_s) / OvershootController.rise_ol_s;

overshoot_reduction_pct_2 = ...
    100 * (OvershootController.overshoot_ol_percent - OvershootController.overshoot_cl_percent) / OvershootController.overshoot_ol_percent;

settling_change_pct_2 = ...
    100 * (OvershootController.settle_cl_s - OvershootController.settle_ol_s) / OvershootController.settle_ol_s;

ImprovementTable = table( ...
    {RiseController.case_name; OvershootController.case_name}, ...
    {'Rise-time reduction'; 'Overshoot reduction'}, ...
    [RiseController.rise_ol_s; OvershootController.rise_ol_s], ...
    [RiseController.rise_cl_s; OvershootController.rise_cl_s], ...
    [rise_reduction_pct_1; -rise_change_pct_2], ...
    [RiseController.overshoot_ol_percent; OvershootController.overshoot_ol_percent], ...
    [RiseController.overshoot_cl_percent; OvershootController.overshoot_cl_percent], ...
    [-overshoot_change_pct_1; overshoot_reduction_pct_2], ...
    [RiseController.settle_ol_s; OvershootController.settle_ol_s], ...
    [RiseController.settle_cl_s; OvershootController.settle_cl_s], ...
    [-settling_change_pct_1; -settling_change_pct_2], ...
    'VariableNames', { ...
        'Case', ...
        'ControllerObjective', ...
        'RiseTime_OL_s', ...
        'RiseTime_CL_s', ...
        'RiseTimeImprovement_percent', ...
        'Overshoot_OL_percent', ...
        'Overshoot_CL_percent', ...
        'OvershootImprovement_percent', ...
        'SettlingTime_OL_s', ...
        'SettlingTime_CL_s', ...
        'SettlingTimeImprovement_percent' ...
    } ...
);

disp(' ');
disp('Controller improvement table');
disp(ImprovementTable);

%% 22. Final open-loop versus closed-loop comparison plot

fig_final = figure('Color','w');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');

ax1 = nexttile;
hold(ax1,'on');
box(ax1,'on');

plot( ...
    ax1, ...
    RiseController.t_ol_s, ...
    RiseController.xv_ol_m*1e6, ...
    'r-', ...
    'LineWidth', 1.8, ...
    'DisplayName','Open-loop' ...
);

plot( ...
    ax1, ...
    RiseController.t_cl_s, ...
    RiseController.xv_cl_m*1e6, ...
    'b--', ...
    'LineWidth', 2.0, ...
    'DisplayName','Closed-loop' ...
);

yline( ...
    ax1, ...
    RiseController.x_ss_ol_m*1e6, ...
    'k:', ...
    'LineWidth', 1.2, ...
    'DisplayName','Steady-state' ...
);

xlabel(ax1, 'Time [s]', 'Interpreter', 'tex');
ylabel(ax1, 'Spool displacement x_v [\mum]', 'Interpreter', 'tex');
title(ax1, ['Speed improvement - ' RiseController.case_name], 'Interpreter', 'tex');
legend(ax1, 'Location','best', 'Interpreter', 'tex');

ax2 = nexttile;
hold(ax2,'on');
box(ax2,'on');

plot( ...
    ax2, ...
    OvershootController.t_ol_s, ...
    OvershootController.xv_ol_m*1e6, ...
    'r-', ...
    'LineWidth', 1.8, ...
    'DisplayName','Open-loop' ...
);

plot( ...
    ax2, ...
    OvershootController.t_cl_s, ...
    OvershootController.xv_cl_m*1e6, ...
    'b--', ...
    'LineWidth', 2.0, ...
    'DisplayName','Closed-loop' ...
);

yline( ...
    ax2, ...
    OvershootController.x_ss_ol_m*1e6, ...
    'k:', ...
    'LineWidth', 1.2, ...
    'DisplayName','Steady-state' ...
);

xlabel(ax2, 'Time [s]', 'Interpreter', 'tex');
ylabel(ax2, 'Spool displacement x_v [\mum]', 'Interpreter', 'tex');
title(ax2, ['Overshoot reduction - ' OvershootController.case_name], 'Interpreter', 'tex');
legend(ax2, 'Location','best', 'Interpreter', 'tex');

file_final_pdf = fullfile(figure_path, 'fig_1b_11_final_comparison.pdf');
exportgraphics(fig_final, file_final_pdf, 'ContentType','vector');

%% 23. Table export

parameter_table_file = fullfile(data_path, 'part1b_parameter_table.csv');
metrics_table_file = fullfile(data_path, 'part1b_open_loop_metrics.csv');
improvement_table_file = fullfile(data_path, 'part1b_controller_improvements.csv');

writetable(ParamTable, parameter_table_file);
writetable(MetricsTable, metrics_table_file);
writetable(ImprovementTable, improvement_table_file);

%% 24. Data structure

part1b_data = struct();
part1b_data.project_name = 'REPORT 2 - PART I(b)';
part1b_data.author = 'Giulio La Sala';
part1b_data.description = 'Open-loop model, pole-placement control design, and performance comparison for MOOG 79 Series servo valves';
part1b_data.date_created = datestr(now, 'yyyy-mm-dd HH:MM:SS');

part1b_data.paths = struct();
part1b_data.paths.script_path = script_path;
part1b_data.paths.root_path = root_path;
part1b_data.paths.figure_path = figure_path;
part1b_data.paths.data_path = data_path;
part1b_data.paths.open_loop_step_pdf = file_step_pdf;
part1b_data.paths.open_loop_metrics_pdf = file_metrics_pdf;
part1b_data.paths.open_loop_bode_pdf = file_bode_pdf;
part1b_data.paths.open_loop_poles_pdf = file_poles_pdf;
part1b_data.paths.final_comparison_pdf = file_final_pdf;
part1b_data.paths.parameter_table_csv = parameter_table_file;
part1b_data.paths.metrics_table_csv = metrics_table_file;
part1b_data.paths.improvement_table_csv = improvement_table_file;

part1b_data.inputs = struct();
part1b_data.inputs.case_name = case_name;
part1b_data.inputs.case_label = case_label;
part1b_data.inputs.family = family;
part1b_data.inputs.response_type = response_type;
part1b_data.inputs.spool_travel = spool_travel;
part1b_data.inputs.f90_Hz = f90_Hz;
part1b_data.inputs.A_dB = A_dB;
part1b_data.inputs.omega_v_rad_s = omega_v_rad_s;
part1b_data.inputs.zeta = zeta;
part1b_data.inputs.xv_max_m = xv_max_m;
part1b_data.inputs.k_v_m_per_V = k_v_m_per_V;
part1b_data.inputs.u_max_V = u_max_V;
part1b_data.inputs.u_step_V = u_step_V;
part1b_data.inputs.tspan_s = tspan_s;
part1b_data.inputs.x0 = x0;
part1b_data.inputs.f_Hz = f_Hz;
part1b_data.inputs.w_rad_s = w_rad_s;

part1b_data.tables = struct();
part1b_data.tables.ParamTable = ParamTable;
part1b_data.tables.MetricsTable = MetricsTable;
part1b_data.tables.SlowestCase = SlowestCase;
part1b_data.tables.HighestOSCase = HighestOSCase;
part1b_data.tables.ImprovementTable = ImprovementTable;

part1b_data.open_loop = struct();
part1b_data.open_loop.A_cell = A_cell;
part1b_data.open_loop.B_cell = B_cell;
part1b_data.open_loop.C_cell = C_cell;
part1b_data.open_loop.D_cell = D_cell;
part1b_data.open_loop.SS_cell = SS_cell;
part1b_data.open_loop.TF_cell = TF_cell;
part1b_data.open_loop.time_responses = TimeResponses;
part1b_data.open_loop.frequency_responses = FrequencyResponses;
part1b_data.open_loop.metrics = Metrics;
part1b_data.open_loop.idx_slowest = idx_slowest;
part1b_data.open_loop.idx_maxOS = idx_maxOS;

part1b_data.controllers = struct();
part1b_data.controllers.rise_time = RiseController;
part1b_data.controllers.overshoot = OvershootController;

part1b_data.improvements = struct();
part1b_data.improvements.rise_reduction_pct_1 = rise_reduction_pct_1;
part1b_data.improvements.overshoot_change_pct_1 = overshoot_change_pct_1;
part1b_data.improvements.settling_change_pct_1 = settling_change_pct_1;
part1b_data.improvements.rise_change_pct_2 = rise_change_pct_2;
part1b_data.improvements.overshoot_reduction_pct_2 = overshoot_reduction_pct_2;
part1b_data.improvements.settling_change_pct_2 = settling_change_pct_2;

%% 25. MAT-file export

mat_file = fullfile(data_path, 'part1b_servo_valve_control_results.mat');
save(mat_file, 'part1b_data');

disp(' ');
disp('Data saved');
fprintf('MAT-file: %s\n', mat_file);
fprintf('Parameter table: %s\n', parameter_table_file);
fprintf('Metrics table: %s\n', metrics_table_file);
fprintf('Improvement table: %s\n', improvement_table_file);
fprintf('Open-loop step-response figure: %s\n', file_step_pdf);
fprintf('Open-loop Bode figure: %s\n', file_bode_pdf);
fprintf('Open-loop pole-map figure: %s\n', file_poles_pdf);
fprintf('Final comparison figure: %s\n', file_final_pdf);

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

%% Local function: desired pole definition

function p_des = desired_poles(wn_des, zeta_des)
%DESIRED_POLES Define second-order desired poles from wn and zeta.

    sigma_des = -zeta_des * wn_des;

    if zeta_des < 1
        wd_des = wn_des * sqrt(1 - zeta_des^2);
        p_des = [
            sigma_des + 1i*wd_des;
            sigma_des - 1i*wd_des
        ];
    else
        p_des = [
            -wn_des;
            -1.2*wn_des
        ];
    end

end

%% Local function: controller plots

function files = plot_controller_results(t_ol, xv_ol, t_cl, xv_cl, x_ss_ol, ...
                                         eig_ol, eig_cl, case_selected, ...
                                         figure_path, tag)
%PLOT_CONTROLLER_RESULTS Plot time response and pole shift for one controller.

    if strcmp(tag, 'rise_time')
        file_step = 'fig_1b_05_step_response_rise_time.pdf';
        file_poles = 'fig_1b_06_pole_shift_rise_time.pdf';
        fig_title = ['Step response - ' case_selected];
    else
        file_step = 'fig_1b_08_step_response_overshoot.pdf';
        file_poles = 'fig_1b_09_pole_shift_overshoot.pdf';
        fig_title = ['Overshoot reduction - ' case_selected];
    end

    fig_step = figure('Color','w');
    hold on;
    box on;

    plot( ...
        t_ol, ...
        xv_ol*1e6, ...
        'r-', ...
        'LineWidth', 1.8, ...
        'DisplayName','Open-loop' ...
    );

    plot( ...
        t_cl, ...
        xv_cl*1e6, ...
        'b--', ...
        'LineWidth', 2.0, ...
        'DisplayName','Closed-loop' ...
    );

    yline( ...
        x_ss_ol*1e6, ...
        'k:', ...
        'LineWidth', 1.2, ...
        'DisplayName','Steady-state' ...
    );

    xlabel('Time [s]', 'Interpreter', 'tex');
    ylabel('Spool displacement x_v [\mum]', 'Interpreter', 'tex');
    title(fig_title, 'Interpreter', 'tex');
    legend('Location','southeast', 'Interpreter', 'tex');

    file_step_path = fullfile(figure_path, file_step);
    exportgraphics(fig_step, file_step_path, 'ContentType','vector');

    fig_poles = figure('Color','w');
    hold on;
    box on;

    plot( ...
        real(eig_ol), ...
        imag(eig_ol), ...
        'ro', ...
        'MarkerSize', 9, ...
        'LineWidth', 1.8, ...
        'DisplayName','Open-loop' ...
    );

    plot( ...
        real(eig_cl), ...
        imag(eig_cl), ...
        'bx', ...
        'MarkerSize', 10, ...
        'LineWidth', 2.0, ...
        'DisplayName','Closed-loop' ...
    );

    eig_ol_sorted = sort_poles_for_plot(eig_ol);
    eig_cl_sorted = sort_poles_for_plot(eig_cl);

    for i = 1:min(numel(eig_ol_sorted), numel(eig_cl_sorted))
        plot( ...
            [real(eig_ol_sorted(i)) real(eig_cl_sorted(i))], ...
            [imag(eig_ol_sorted(i)) imag(eig_cl_sorted(i))], ...
            'k--', ...
            'HandleVisibility','off' ...
        );
    end

    xline(0, 'b--', 'LineWidth', 1.2, 'HandleVisibility','off');
    yline(0, 'b--', 'LineWidth', 1.2, 'HandleVisibility','off');

    xlabel('Real part of \lambda_i [rad/s]', 'Interpreter', 'tex');
    ylabel('Imaginary part of \lambda_i [rad/s]', 'Interpreter', 'tex');
    title(['Pole shift - ' case_selected], 'Interpreter', 'tex');
    legend('Location','east', 'Interpreter', 'tex');

    file_poles_path = fullfile(figure_path, file_poles);
    exportgraphics(fig_poles, file_poles_path, 'ContentType','vector');

    files = struct();
    files.step_response = file_step_path;
    files.pole_shift = file_poles_path;

end

%% Local function: gain sweep plot

function file_path = plot_gain_sweep(A_ol, B_ol, eig_ol, eig_cl, ...
                                     g1_best, g2_best, figure_path, filename)
%PLOT_GAIN_SWEEP Plot eigenvalue migration from open loop to selected gains.

    Nfam = 60;
    alpha_family = linspace(0, 1.2, Nfam);

    g1_family = alpha_family * g1_best;
    g2_family = alpha_family * g2_best;

    lambda1 = zeros(Nfam,1);
    lambda2 = zeros(Nfam,1);

    for i = 1:Nfam

        G_i = [g1_family(i), g2_family(i)];
        A_cl_i = A_ol - B_ol*G_i;

        lambda_i = eig(A_cl_i);
        lambda_i = sort_poles_for_plot(lambda_i);

        lambda1(i) = lambda_i(1);
        lambda2(i) = lambda_i(2);

    end

    fig = figure('Color','w');
    tiledlayout(1,3,'TileSpacing','compact','Padding','compact');

    ax1 = nexttile;
    hold(ax1,'on');
    box(ax1,'on');

    h1 = plot( ...
        ax1, ...
        real(lambda1), ...
        imag(lambda1)/(2*pi), ...
        'b.', ...
        'LineWidth', 1.4, ...
        'DisplayName','\lambda_1' ...
    );

    h2 = plot( ...
        ax1, ...
        real(lambda2), ...
        imag(lambda2)/(2*pi), ...
        'm.', ...
        'LineWidth', 1.4, ...
        'DisplayName','\lambda_2' ...
    );

    h_ol = plot( ...
        ax1, ...
        real(eig_ol), ...
        imag(eig_ol)/(2*pi), ...
        'ro', ...
        'MarkerSize', 8, ...
        'LineWidth', 1.6, ...
        'DisplayName','Open-loop' ...
    );

    h_cl = plot( ...
        ax1, ...
        real(eig_cl), ...
        imag(eig_cl)/(2*pi), ...
        'rx', ...
        'MarkerSize', 9, ...
        'LineWidth', 1.8, ...
        'DisplayName','Closed-loop' ...
    );

    yline(ax1, 0, 'b--', 'LineWidth', 1.2, 'HandleVisibility','off');

    xlabel(ax1, 'Real part of \lambda_i [rad/s]', 'Interpreter', 'tex');
    ylabel(ax1, 'Imaginary part of \lambda_i [Hz]', 'Interpreter', 'tex');
    title(ax1, 'Eigenvalue map', 'Interpreter', 'tex');

    ax2 = nexttile;
    hold(ax2,'on');
    box(ax2,'on');

    plot(ax2, g1_family, imag(lambda1)/(2*pi), 'b.', 'LineWidth', 1.4);
    plot(ax2, g1_family, imag(lambda2)/(2*pi), 'm.', 'LineWidth', 1.4);
    plot(ax2, g1_best, imag(eig_cl(1))/(2*pi), 'rx', 'MarkerSize', 9, 'LineWidth', 1.8);

    xline(ax2, 0, 'b--', 'LineWidth', 1.2, 'HandleVisibility','off');
    xlabel(ax2, 'Displacement gain g_1 [V/m]', 'Interpreter', 'tex');
    ylabel(ax2, 'Imaginary part of \lambda_i [Hz]', 'Interpreter', 'tex');
    title(ax2, 'Proportional gain', 'Interpreter', 'tex');

    ax3 = nexttile;
    hold(ax3,'on');
    box(ax3,'on');

    plot(ax3, g2_family, real(lambda1), 'b.', 'LineWidth', 1.4);
    plot(ax3, g2_family, real(lambda2), 'm.', 'LineWidth', 1.4);
    plot(ax3, g2_best, real(eig_cl(1)), 'rx', 'MarkerSize', 9, 'LineWidth', 1.8);

    xlabel(ax3, 'Velocity gain g_2 [V/(m/s)]', 'Interpreter', 'tex');
    ylabel(ax3, 'Real part of \lambda_i [rad/s]', 'Interpreter', 'tex');
    title(ax3, 'Derivative gain', 'Interpreter', 'tex');

    lgd = legend( ...
        [h1 h2 h_ol h_cl], ...
        {'\lambda_1', '\lambda_2', 'Open-loop', 'Closed-loop'}, ...
        'Orientation','horizontal', ...
        'NumColumns',4, ...
        'Interpreter', 'tex' ...
    );
    lgd.Layout.Tile = 'south';

    file_path = fullfile(figure_path, filename);
    exportgraphics(fig, file_path, 'ContentType','vector');

end

%% Local function: pole information printout

function print_pole_information(title_text, case_name, lambda_ol, lambda_cl)
%PRINT_POLE_INFORMATION Print modal properties of open- and closed-loop poles.

    disp(' ');
    disp(title_text);
    fprintf('Case: %s\n', case_name);

    lambda_ol = sort_poles_for_plot(lambda_ol);
    lambda_cl = sort_poles_for_plot(lambda_cl);

    for k = 1:numel(lambda_ol)

        sigma = real(lambda_ol(k));
        wd = abs(imag(lambda_ol(k)));
        wn = abs(lambda_ol(k));
        zeta_k = -sigma/wn;
        fd = wd/(2*pi);

        fprintf('\nOpen-loop pole %d: %.4f %+ .4fi rad/s\n', ...
            k, sigma, imag(lambda_ol(k)));
        fprintf('  wn   = %.4f rad/s\n', wn);
        fprintf('  zeta = %.4f\n', zeta_k);
        fprintf('  fd   = %.4f Hz\n', fd);

    end

    for k = 1:numel(lambda_cl)

        sigma = real(lambda_cl(k));
        wd = abs(imag(lambda_cl(k)));
        wn = abs(lambda_cl(k));
        zeta_k = -sigma/wn;
        fd = wd/(2*pi);

        fprintf('\nClosed-loop pole %d: %.4f %+ .4fi rad/s\n', ...
            k, sigma, imag(lambda_cl(k)));
        fprintf('  wn   = %.4f rad/s\n', wn);
        fprintf('  zeta = %.4f\n', zeta_k);
        fprintf('  fd   = %.4f Hz\n', fd);

    end

end

%% Local function: pole sorting

function lambda_sorted = sort_poles_for_plot(lambda)
%SORT_POLES_FOR_PLOT Sort poles by descending imaginary part.

    [~, idx] = sort(imag(lambda), 'descend');
    lambda_sorted = lambda(idx);

end
