%% REPORT 2 - PART II(b)
% Hydraulic Cylinder Coupled to Servovalve Dynamics
%
% Author: Giulio La Sala
%
% This script supports Part II(b) of Report 2 for the course Fluid Power
% and Motion Control. It collects industrial hydraulic cylinder data from
% the Bosch Rexroth catalogue, couples the selected cylinder geometries to
% selected MOOG 79 Series servovalves, evaluates open-loop eigenvalues, and
% simulates linearized time responses to step and sinusoidal valve inputs.
%
% Main tasks:
%   1) Collect catalogue cylinder geometry and flow data.
%   2) Study the influence of cylinder geometry on open-loop eigenvalues.
%   3) Study the influence of stroke length on the hydraulic volume effect.
%   4) Study the influence of supply pressure on the coupled system.
%   5) Simulate linearized step-input responses.
%   6) Simulate linearized sinusoidal-input responses.
%
% State vector for the coupled linearized model:
%
%     X = [Dp1; Dp2; Dxp; Dvp; Dxv; Dvv]
%
% where D denotes perturbation around the selected operating point.

clear; clc; close all;

%% 1. Project paths and graphic defaults

script_path = fileparts(mfilename('fullpath'));
root_path   = fileparts(script_path);

data_part1a_path = fullfile(root_path, 'DATAS', 'PART 1A');
data_part1b_path = fullfile(root_path, 'DATAS', 'PART 1B');

data_part2b_path = fullfile(root_path, 'DATAS', 'PART 2B');
figure_path      = fullfile(root_path, 'FIGURES', 'PART 2B');

if ~exist(data_part2b_path, 'dir')
    mkdir(data_part2b_path);
end

if ~exist(figure_path, 'dir')
    mkdir(figure_path);
end

set(groot, 'DefaultTextInterpreter', 'none');
set(groot, 'DefaultLegendInterpreter', 'none');

set(groot, 'DefaultAxesFontName',   'Courier New');
set(groot, 'DefaultTextFontName',   'Courier New');
set(groot, 'DefaultLegendFontName', 'Courier New');

set(groot, 'DefaultAxesFontWeight', 'bold');
set(groot, 'DefaultTextFontWeight', 'bold');


%% 2. Unit conversions

mm_to_m  = 1e-3;
cm2_to_m2 = 1e-4;
Lmin_to_m3s = 1e-3/60;

%% 3. Catalogue data
%  Bosch Rexroth mill-type cylinders, nominal pressure 250 bar

Cylinder(1).Name = "Rexroth CGH1 50/36";
Cylinder(1).D_mm = 50;
Cylinder(1).d_mm = 36;
Cylinder(1).A1_cm2 = 19.63;    % piston area
Cylinder(1).A2_cm2 = 10.19;    % rod area
Cylinder(1).A3_cm2 = 9.45;     % annulus area
Cylinder(1).qV1_Lmin = 11.8;
Cylinder(1).qV2_Lmin = 6.1;
Cylinder(1).qV3_Lmin = 5.7;
Cylinder(1).StrokeMax_mm = 2000;

Cylinder(2).Name = "Rexroth CGH1 80/45";
Cylinder(2).D_mm = 80;
Cylinder(2).d_mm = 45;
Cylinder(2).A1_cm2 = 50.26;
Cylinder(2).A2_cm2 = 15.90;
Cylinder(2).A3_cm2 = 34.36;
Cylinder(2).qV1_Lmin = 30.2;
Cylinder(2).qV2_Lmin = 9.5;
Cylinder(2).qV3_Lmin = 20.7;
Cylinder(2).StrokeMax_mm = 2000;

Cylinder(3).Name = "Rexroth CGH1 125/70";
Cylinder(3).D_mm = 125;
Cylinder(3).d_mm = 70;
Cylinder(3).A1_cm2 = 122.72;
Cylinder(3).A2_cm2 = 38.48;
Cylinder(3).A3_cm2 = 84.24;
Cylinder(3).qV1_Lmin = 73.6;
Cylinder(3).qV2_Lmin = 23.1;
Cylinder(3).qV3_Lmin = 50.5;
Cylinder(3).StrokeMax_mm = 3000;

Cylinder(4).Name = "Rexroth CGH1 160/110";
Cylinder(4).D_mm = 160;
Cylinder(4).d_mm = 110;
Cylinder(4).A1_cm2 = 201.06;
Cylinder(4).A2_cm2 = 95.06;
Cylinder(4).A3_cm2 = 106.00;
Cylinder(4).qV1_Lmin = 120.6;
Cylinder(4).qV2_Lmin = 57.0;
Cylinder(4).qV3_Lmin = 63.6;
Cylinder(4).StrokeMax_mm = 3000;

Cylinder(5).Name = "Rexroth CGH1 220/160";
Cylinder(5).D_mm = 220;
Cylinder(5).d_mm = 160;
Cylinder(5).A1_cm2 = 380.1;
Cylinder(5).A2_cm2 = 201.0;
Cylinder(5).A3_cm2 = 179.1;
Cylinder(5).qV1_Lmin = 228.1;
Cylinder(5).qV2_Lmin = 120.7;
Cylinder(5).qV3_Lmin = 107.4;
Cylinder(5).StrokeMax_mm = 6000;

%% 4. Derived geometrical parameters for the model

N = numel(Cylinder);

Name          = strings(N,1);
D_mm          = zeros(N,1);
d_mm          = zeros(N,1);
D_m           = zeros(N,1);
d_m           = zeros(N,1);

A_piston_m2   = zeros(N,1);
A_rod_m2      = zeros(N,1);
A_annulus_m2  = zeros(N,1);

AreaRatio     = zeros(N,1);
StrokeMax_m   = zeros(N,1);

A_model_1_m2 = zeros(N,1);
A_model_2_m2 = zeros(N,1);

qV1_m3s       = zeros(N,1);
qV2_m3s       = zeros(N,1);
qV3_m3s       = zeros(N,1);

qV_model_1_m3s = zeros(N,1);
qV_model_2_m3s = zeros(N,1);


for i = 1:N

    Name(i) = Cylinder(i).Name;

    D_mm(i) = Cylinder(i).D_mm;
    d_mm(i) = Cylinder(i).d_mm;

    D_m(i) = D_mm(i)*mm_to_m;
    d_m(i) = d_mm(i)*mm_to_m;

    A_piston_m2(i)  = Cylinder(i).A1_cm2*cm2_to_m2;
    A_rod_m2(i)     = Cylinder(i).A2_cm2*cm2_to_m2;
    A_annulus_m2(i) = Cylinder(i).A3_cm2*cm2_to_m2;

    % Model effective areas for CGH1 double-rod cylinder
    % Catalogue notation:
    %   A1 = full piston area
    %   A2 = rod cross-sectional area
    %   A3 = ring/annulus area = A1 - A2
    %
    % Double-rod cylinder:
    %   effective area is A3 on both sides.
    
    A_model_1_m2(i) = A_annulus_m2(i);
    A_model_2_m2(i) = A_annulus_m2(i);
    
    % For double-rod operation, both sides use the annulus/ring flow qV3.
    qV1_m3s(i) = Cylinder(i).qV1_Lmin*Lmin_to_m3s;
    qV2_m3s(i) = Cylinder(i).qV2_Lmin*Lmin_to_m3s;
    qV3_m3s(i) = Cylinder(i).qV3_Lmin*Lmin_to_m3s;

    qV_model_1_m3s(i) = qV3_m3s(i);
    qV_model_2_m3s(i) = qV3_m3s(i);

    AreaRatio(i) = A_piston_m2(i)/A_annulus_m2(i);

    StrokeMax_m(i) = Cylinder(i).StrokeMax_mm*mm_to_m;

end

%% 5. Cylinder report table and data storage

CylinderTable = table( ...
    Name, ...
    D_mm, d_mm, ...
    A_piston_m2, A_rod_m2, A_annulus_m2, ...
    A_model_1_m2, A_model_2_m2, ...
    AreaRatio, ...
    StrokeMax_m, ...
    qV1_m3s, qV2_m3s, qV3_m3s, ...
    qV_model_1_m3s, qV_model_2_m3s, ...
    'VariableNames', { ...
        'Cylinder', ...
        'PistonDiameter_mm', ...
        'RodDiameter_mm', ...
        'PistonArea_m2', ...
        'RodArea_m2', ...
        'AnnulusArea_m2', ...
        'ModelArea1_m2', ...
        'ModelArea2_m2', ...
        'AreaRatio_Apiston_Aannulus', ...
        'MaxStroke_m', ...
        'qV1_m3_s', ...
        'qV2_m3_s', ...
        'qV3_m3_s', ...
        'Model_qV1_m3_s', ...
        'Model_qV2_m3_s' ...
    });
disp(' ');
disp('Hydraulic Cylinder Geometrical Parameters');
disp(CylinderTable);

writetable(CylinderTable, fullfile(data_part2b_path, 'part2b_cylinder_catalogue_data.csv'));

cylinder_data = struct();
cylinder_data.Cylinder      = Cylinder;
cylinder_data.CylinderTable = CylinderTable;

cylinder_data.model_note = ...
    "Catalogue notation: A1 = piston area, A2 = rod cross-sectional area, A3 = annulus area. " + ...
    "For CGH1 double-rod cylinders, the effective hydraulic area is A3 on both chambers.";

cylinder_data.model.A1_m2 = A_model_1_m2;
cylinder_data.model.A2_m2 = A_model_2_m2;
cylinder_data.model.StrokeMax_m = StrokeMax_m;

cylinder_mat_file = fullfile(data_part2b_path, 'part2b_cylinder_catalogue_data.mat');
save(cylinder_mat_file, 'cylinder_data');

disp(' ');
disp('Cylinder Data Saved');
fprintf('%s\n', cylinder_mat_file);

%% 6. Load selected valve data from Part I(b)

part1b_file = fullfile(data_part1b_path, 'part1b_servo_valve_control_results.mat');

if ~isfile(part1b_file)
    error('Part I(b) data file not found: %s', part1b_file);
end

load(part1b_file, 'part1b_data');

ValveTable_all = part1b_data.tables.ParamTable;

selected_valve_cases = {
    '79-1XXX Standard - 100%';
    '79-2XXX Standard - 10%';
    '79-2XXX High - 100%'
};

idx_valves = false(height(ValveTable_all),1);

for i = 1:numel(selected_valve_cases)
    idx_valves = idx_valves | strcmp(ValveTable_all.Case, selected_valve_cases{i});
end

ValveTable = ValveTable_all(idx_valves,:);

% Reorder according to selected_valve_cases
[~, order_idx] = ismember(selected_valve_cases, ValveTable.Case);
ValveTable = ValveTable(order_idx,:);

disp(' ');
disp('Selected Moog 79 Valve Parameters');
disp(ValveTable);

writetable(ValveTable, fullfile(data_part2b_path, 'part2b_selected_valve_data.csv'));

valve_data = struct();
valve_data.source_file = part1b_file;
valve_data.selected_cases = selected_valve_cases;
valve_data.ValveTable = ValveTable;

valve_data.parameters.case_name      = ValveTable.Case;
valve_data.parameters.family         = ValveTable.Family;
valve_data.parameters.response_type  = ValveTable.ResponseType;
valve_data.parameters.spool_travel   = ValveTable.SpoolTravel;
valve_data.parameters.f90_Hz         = ValveTable.f90_Hz;
valve_data.parameters.omega_v_rad_s  = ValveTable.omega_v_rad_s;
valve_data.parameters.A_dB           = ValveTable.A_dB;
valve_data.parameters.zeta           = ValveTable.zeta;
valve_data.parameters.xv_max_m       = ValveTable.xv_max_m;
valve_data.parameters.k_v_m_per_V    = ValveTable.k_v_m_per_V;

valve_mat_file = fullfile(data_part2b_path, 'part2b_selected_valve_data.mat');
save(valve_mat_file, 'valve_data');

disp(' ');
disp('Selected Valve Data Saved');
fprintf('%s\n', valve_mat_file);

%% 7. Task 2: geometric design parameters of the cylinder
%  Open-loop eigenvalue analysis of cylinder + servo valve dynamics

disp(' ');
disp('');
disp('TASK 2 - GEOMETRIC DESIGN PARAMETER OF THE CYLINDER');
disp('');

%  7.1 Physical parameters
par.beta   = 1.0e9;       % effective bulk modulus [Pa]
par.m      = 1000;        % moving mass [kg]
par.Stroke = 0.8;         % common operating stroke [m]

par.Cq     = 0.67;        % valve discharge coefficient [-]
par.w      = 0.003962;    % valve area gradient [m]
par.Kf     = 500000;      % load stiffness [N/m]
par.Df     = 10000;       % viscous damping [N/(m/s)]
par.rho    = 857;         % oil density [kg/m^3]
par.g      = 9.81;        % gravity [m/s^2]

% Fixed supply pressure for the geometrical study
ps_bar = 210;
ps     = ps_bar * 1e5;    % [Pa]

% Leakage coefficient, set to zero for ideal valve
Kc0 = 0;

% Small pressure-drop floor to avoid singular valve derivatives

fprintf('Supply pressure fixed at p_s = %.1f bar\n', ps_bar);
fprintf('Common operating stroke used for all cylinders: %.3f m\n', par.Stroke);

%  7.2 Extract cylinder and valve data
CylinderTable = cylinder_data.CylinderTable;
ValveTable    = valve_data.ValveTable;

nCyl   = height(CylinderTable);
nValve = height(ValveTable);

A_open_cell = cell(nCyl,nValve);
Eig_cell    = cell(nCyl,nValve);

Task2Summary = [];

%  7.3 Loop over cylinders and valves

for ic = 1:nCyl

    cyl_name = string(CylinderTable.Cylinder(ic));

    % Model convention:
    A1 = CylinderTable.ModelArea1_m2(ic);
    A2 = CylinderTable.ModelArea2_m2(ic);

    % Common operating stroke, piston initially at mid-stroke
    V10 = A1 * par.Stroke/2;
    V20 = A2 * par.Stroke/2;

    % Static pressure estimate around a balanced operating condition
    % This keeps both chamber pressures positive and avoids singular points.
    P10 = (ps + par.m*par.g/A1)/2;
    P20 = (ps - par.m*par.g/A2)/2;

    dp1_ref = ps - P10;
    dp2_ref = P20;

    for iv = 1:nValve

        valve_name = string(ValveTable.Case(iv));

        omega_v = ValveTable.omega_v_rad_s(iv);
        zeta_v  = ValveTable.zeta(iv);

        % For the eigenvalue study, the valve is linearized at a small
        % representative spool opening. This avoids Kc = 0 at exact null.
        xv_max = ValveTable.xv_max_m(iv);
        xv0    = 0.10 * xv_max;

        % Valve linearized coefficients
        Kq1 = par.Cq * par.w * sqrt((2/par.rho) * dp1_ref);
        Kq2 = par.Cq * par.w * sqrt((2/par.rho) * dp2_ref);

        Kc1 = par.Cq * par.w * xv0 / (2 * sqrt(par.rho * dp1_ref));
        Kc2 = par.Cq * par.w * xv0 / (2 * sqrt(par.rho * dp2_ref));

        % Open-loop state matrix
        %
        % State vector:
        % x = [Dp1; Dp2; Dxp; Dvp; Dxv; Dxv_dot]

        A_open = [ ...
            -par.beta*(Kc1 + Kc0)/V10,   par.beta*Kc0/V10,          0,   -par.beta*A1/V10,    par.beta*Kq1/V10,     0;
            -par.beta*Kc0/V20,          -par.beta*(Kc2 - Kc0)/V20,  0,    par.beta*A2/V20,   -par.beta*Kq2/V20,     0;
             0,                           0,                        0,    1,                  0,                    0;
             A1/par.m,                   -A2/par.m,                -par.Kf/par.m, -par.Df/par.m, 0,                 0;
             0,                           0,                        0,    0,                  0,                    1;
             0,                           0,                        0,    0,                 -omega_v^2,           -2*zeta_v*omega_v];

        lambda = eig(A_open);

        A_open_cell{ic,iv} = A_open;
        Eig_cell{ic,iv}    = lambda;

        fprintf('A1 = %.4e m^2, A2 = %.4e m^2\n', A1, A2);
        fprintf('V10 = %.4e m^3, V20 = %.4e m^3\n', V10, V20);
        fprintf('dp1_ref = %.4f bar, dp2_ref = %.4f bar\n', dp1_ref/1e5, dp2_ref/1e5);
        fprintf('Kq1 = %.4e, Kq2 = %.4e [(m^3/s)/m]\n', Kq1, Kq2);
        fprintf('Kc1 = %.4e, Kc2 = %.4e [(m^3/s)/Pa]\n', Kc1, Kc2);
        fprintf('omega_v = %.4f rad/s, zeta = %.4f\n', omega_v, zeta_v);

        for k = 1:numel(lambda)
            fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
                k, real(lambda(k)), imag(lambda(k)));
        end

        if any(real(lambda) >= 0)
            fprintf('WARNING: at least one eigenvalue has non-negative real part.\n');
        else
            fprintf('Stability check: stable open-loop linear model.\n');
        end

        for k = 1:numel(lambda)
            Task2Summary = [Task2Summary; ...
                ic, iv, k, ...
                A1, A2, V10, V20, ...
                ps_bar, xv0, ...
                Kq1, Kq2, Kc1, Kc2, ...
                omega_v, zeta_v, ...
                real(lambda(k)), imag(lambda(k))];
        end

    end
end

%  7.4 Summary table

Task2EigenTable = array2table(Task2Summary, ...
    'VariableNames', { ...
    'CylinderIndex', ...
    'ValveIndex', ...
    'EigenvalueIndex', ...
    'A1_m2', ...
    'A2_m2', ...
    'V10_m3', ...
    'V20_m3', ...
    'ps_bar', ...
    'xv0_m', ...
    'Kq1', ...
    'Kq2', ...
    'Kc1', ...
    'Kc2', ...
    'omega_v_rad_s', ...
    'zeta', ...
    'Real_lambda_rad_s', ...
    'Imag_lambda_rad_s'});

disp(' ');
disp('Task 2 Eigenvalue Summary');
disp(Task2EigenTable);

writetable(Task2EigenTable, fullfile(data_part2b_path, 'part2b_task2_geometric_eigenvalue_analysis.csv'));


%  7.5 Plot 1 - full eigenvalue map

fig_full = figure('Color','w');
tiledlayout(1,nValve,'TileSpacing','compact','Padding','compact');

cyl_colors = lines(nCyl);

for iv = 1:nValve

    nexttile;
    hold on; box on;

    for ic = 1:nCyl

        lambda = Eig_cell{ic,iv};

        plot(real(lambda), imag(lambda), ...
            'o', ...
            'Color', cyl_colors(ic,:), ...
            'MarkerSize', 7, ...
            'LineWidth', 1.5, ...
            'DisplayName', char(CylinderTable.Cylinder(ic)));

    end

    xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
    yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

    xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
    ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
    title(char(ValveTable.Case(iv)), 'Interpreter','none');



end

lgd = legend('Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',5);
lgd.Layout.Tile = 'south';


file_full = fullfile(figure_path, 'fig_1_task2_open_loop_eigenvalues_full.pdf');
exportgraphics(fig_full, file_full, 'ContentType','vector');

%  7.6 Plot 2 - zoom near origin

fig_zoom = figure('Color','w');
tiledlayout(1,nValve,'TileSpacing','compact','Padding','compact');

for iv = 1:nValve

    nexttile;
    hold on; box on;

    all_real = [];
    all_imag = [];

    for ic = 1:nCyl

        lambda = Eig_cell{ic,iv};

        % Remove very fast valve poles for automatic zoom scaling
        lambda_zoom = lambda(abs(imag(lambda)) < 0.75*ValveTable.omega_v_rad_s(iv));

        all_real = [all_real; real(lambda_zoom)];
        all_imag = [all_imag; imag(lambda_zoom)];

        plot(real(lambda_zoom), imag(lambda_zoom), ...
            'o', ...
            'Color', cyl_colors(ic,:), ...
            'MarkerSize', 7, ...
            'LineWidth', 1.5, ...
            'DisplayName', char(CylinderTable.Cylinder(ic)));

    end

    xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
    yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

    if ~isempty(all_real)
        x_margin = 0.15 * max(abs(all_real));
        y_margin = 0.15 * max(abs(all_imag));

        if x_margin == 0
            x_margin = 1;
        end
        if y_margin == 0
            y_margin = 1;
        end

        xlim([min(all_real)-x_margin, max(all_real)+x_margin]);
        ylim([min(all_imag)-y_margin, max(all_imag)+y_margin]);
    end

    xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
    ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
    title(char(ValveTable.Case(iv)), 'Interpreter','none');

end

lgd = legend('Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',5);
lgd.Layout.Tile = 'south';


file_zoom = fullfile(figure_path, 'fig_2_task2_open_loop_eigenvalues_zoom.pdf');
exportgraphics(fig_zoom, file_zoom, 'ContentType','vector');


%  7.7 Save Task 2 results
task2_data = struct();

task2_data.description = 'Task 2 - Influence of cylinder geometrical parameters on open-loop eigenvalues';
task2_data.parameters  = par;
task2_data.ps_bar      = ps_bar;

task2_data.CylinderTable = CylinderTable;
task2_data.ValveTable    = ValveTable;

task2_data.A_open_cell = A_open_cell;
task2_data.Eig_cell    = Eig_cell;
task2_data.EigenTable  = Task2EigenTable;

task2_data.figures.full_map = file_full;
task2_data.figures.zoom_map = file_zoom;

task2_mat_file = fullfile(data_part2b_path, 'part2b_task2_geometric_eigenvalue_analysis.mat');
save(task2_mat_file, 'task2_data');

disp(' ');
disp('Task 2 Data Saved');
fprintf('%s\n', task2_mat_file);

disp(' ');
disp('Task 2 Figures Saved');
fprintf('%s\n', file_full);
fprintf('%s\n', file_zoom);

%% 8. Task 2 additional study: stroke-length sweep
%  Volume effect with fixed cylinder and selected valves

fprintf('TASK 2 - STROKE SWEEP (VOLUME EFFECT)\n');

% Representative cylinder for L sweep
cyl_idx = 3;   % Rexroth CDH1 125/70

A1 = CylinderTable.ModelArea1_m2(cyl_idx);
A2 = CylinderTable.ModelArea2_m2(cyl_idx);
cyl_name = string(CylinderTable.Cylinder(cyl_idx));

fprintf('Selected cylinder: %s\n', cyl_name);
fprintf('A1 = %.4e m^2, A2 = %.4e m^2\n', A1, A2);

% Stroke sweep [m]
L_vec = [0.5 1.0 1.5 2.0 3.0];
nL = numel(L_vec);

% Fixed operating condition
ps_bar = 210;
ps = ps_bar * 1e5;

Kc0 = 0;

nValve = height(ValveTable);

Eig_L_cell = cell(nL,nValve);
A_L_cell   = cell(nL,nValve);

Summary_L = [];

for iL = 1:nL

    L = L_vec(iL);

    V10 = A1 * L/2;
    V20 = A2 * L/2;

    % Same reference-pressure logic used in the cylinder sweep
    P10 = (ps + par.m*par.g/A1)/2;
    P20 = (ps - par.m*par.g/A2)/2;

    dp1_ref = ps - P10;
    dp2_ref = P20;

    for iv = 1:nValve

        valve_name = string(ValveTable.Case(iv));

        omega_v = ValveTable.omega_v_rad_s(iv);
        zeta_v  = ValveTable.zeta(iv);

        xv_max = ValveTable.xv_max_m(iv);
        xv0    = 0.10 * xv_max;

        Kq1 = par.Cq * par.w * sqrt((2/par.rho) * dp1_ref);
        Kq2 = par.Cq * par.w * sqrt((2/par.rho) * dp2_ref);

        Kc1 = par.Cq * par.w * xv0 / (2 * sqrt(par.rho * dp1_ref));
        Kc2 = par.Cq * par.w * xv0 / (2 * sqrt(par.rho * dp2_ref));

        % State vector:
        % x = [Dp1; Dp2; Dxp; Dvp; Dxv; Dxv_dot]
        A_open_L = [ ...
            -par.beta*(Kc1 + Kc0)/V10,   par.beta*Kc0/V10,          0,   -par.beta*A1/V10,    par.beta*Kq1/V10,     0;
            -par.beta*Kc0/V20,          -par.beta*(Kc2 - Kc0)/V20,  0,    par.beta*A2/V20,   -par.beta*Kq2/V20,     0;
             0,                           0,                        0,    1,                  0,                    0;
             A1/par.m,                   -A2/par.m,                -par.Kf/par.m, -par.Df/par.m, 0,                 0;
             0,                           0,                        0,    0,                  0,                    1;
             0,                           0,                        0,    0,                 -omega_v^2,           -2*zeta_v*omega_v];

        lambda_L = eig(A_open_L);

        A_L_cell{iL,iv}   = A_open_L;
        Eig_L_cell{iL,iv} = lambda_L;

        fprintf('V10 = %.4e m^3, V20 = %.4e m^3\n', V10, V20);
        fprintf('dp1_ref = %.4f bar, dp2_ref = %.4f bar\n', dp1_ref/1e5, dp2_ref/1e5);

        for k = 1:numel(lambda_L)
            fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
                k, real(lambda_L(k)), imag(lambda_L(k)));
        end

        for k = 1:numel(lambda_L)
            Summary_L = [Summary_L; ...
                iL, iv, k, ...
                L, V10, V20, ...
                ps_bar, xv0, ...
                Kq1, Kq2, Kc1, Kc2, ...
                omega_v, zeta_v, ...
                real(lambda_L(k)), imag(lambda_L(k))];
        end

    end
end

Task2_L_EigenTable = array2table(Summary_L, ...
    'VariableNames', { ...
    'LIndex', ...
    'ValveIndex', ...
    'EigenvalueIndex', ...
    'Stroke_m', ...
    'V10_m3', ...
    'V20_m3', ...
    'ps_bar', ...
    'xv0_m', ...
    'Kq1', ...
    'Kq2', ...
    'Kc1', ...
    'Kc2', ...
    'omega_v_rad_s', ...
    'zeta', ...
    'Real_lambda_rad_s', ...
    'Imag_lambda_rad_s'});

disp(' ');
disp('Task 2 L-Sweep Eigenvalue Summary');
disp(Task2_L_EigenTable);

writetable(Task2_L_EigenTable, fullfile(data_part2b_path, 'part2b_task2_L_sweep_eigenvalue_analysis.csv'));

% 8.1 Plot - full L sweep

fig_L_full = figure('Color','w');
tiledlayout(1,nValve,'TileSpacing','compact','Padding','compact');

L_colors = lines(nL);

for iv = 1:nValve

    nexttile;
    hold on; box on;

    for iL = 1:nL

        lambda_L = Eig_L_cell{iL,iv};

        plot(real(lambda_L), imag(lambda_L), ...
            'o', ...
            'Color', L_colors(iL,:), ...
            'MarkerSize', 7, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('L = %.1f m', L_vec(iL)));

    end

    xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
    yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

    xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
    ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
    title(char(ValveTable.Case(iv)), 'Interpreter','none');

end

lgd = legend('Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',5);
lgd.Layout.Tile = 'south';


file_L_full = fullfile(figure_path, 'fig_3_task2_L_sweep_eigenvalues_full.pdf');
exportgraphics(fig_L_full, file_L_full, 'ContentType','vector');

%  8.2 Plot - zoom on cylinder-dominated modes

fig_L_zoom = figure('Color','w');
tiledlayout(1,nValve,'TileSpacing','compact','Padding','compact');

for iv = 1:nValve

    nexttile;
    hold on; box on; 

    all_real = [];
    all_imag = [];

    for iL = 1:nL

        lambda_L = Eig_L_cell{iL,iv};

        lambda_zoom = lambda_L(abs(imag(lambda_L)) < 0.75*ValveTable.omega_v_rad_s(iv));

        all_real = [all_real; real(lambda_zoom)];
        all_imag = [all_imag; imag(lambda_zoom)];

        plot(real(lambda_zoom), imag(lambda_zoom), ...
            'o', ...
            'Color', L_colors(iL,:), ...
            'MarkerSize', 7, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('L = %.1f m', L_vec(iL)));

    end

    xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
    yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

    if ~isempty(all_real)
        x_margin = 0.15 * max(abs(all_real));
        y_margin = 0.15 * max(abs(all_imag));

        if x_margin == 0
            x_margin = 1;
        end
        if y_margin == 0
            y_margin = 1;
        end

        xlim([min(all_real)-x_margin, max(all_real)+x_margin]);
        ylim([min(all_imag)-y_margin, max(all_imag)+y_margin]);
    end

    xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
    ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
    title(char(ValveTable.Case(iv)), 'Interpreter','none');

end

lgd = legend('Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',5);
lgd.Layout.Tile = 'south';


file_L_zoom = fullfile(figure_path, 'fig_4_task2_L_sweep_eigenvalues_zoom.pdf');
exportgraphics(fig_L_zoom, file_L_zoom, 'ContentType','vector');

%  8.3 Save Task 2 additional study results

task2_L_data = struct();

task2_L_data.description = 'Task 2 - Stroke sweep to isolate chamber volume effect';
task2_L_data.selected_cylinder_index = cyl_idx;
task2_L_data.selected_cylinder_name  = cyl_name;
task2_L_data.L_vec = L_vec;

task2_L_data.CylinderTable = CylinderTable;
task2_L_data.ValveTable    = ValveTable;

task2_L_data.A_L_cell   = A_L_cell;
task2_L_data.Eig_L_cell = Eig_L_cell;
task2_L_data.EigenTable = Task2_L_EigenTable;

task2_L_data.figures.full_map = file_L_full;
task2_L_data.figures.zoom_map = file_L_zoom;

task2_L_mat_file = fullfile(data_part2b_path, 'part2b_task2_L_sweep_eigenvalue_analysis.mat');
save(task2_L_mat_file, 'task2_L_data');

disp(' ');
disp('Task 2 L-Sweep Data Saved');
fprintf('%s\n', task2_L_mat_file);

disp(' ');
disp('Task 2 L-Sweep Figures Saved');
fprintf('%s\n', file_L_full);
fprintf('%s\n', file_L_zoom);

%% 9. Task 3: operational parameters
%  Pressure sweep with pressure-dependent valve parameters

disp(' ');
disp('');
disp('TASK 3 - OPERATIONAL PARAMETERS: SUPPLY PRESSURE SWEEP');
disp('');

%  9.1 Pressure range
ps_vec_bar_task3 = [180 210 250 300 350];
ps_vec_task3     = ps_vec_bar_task3 * 1e5;
ps_vec_psi_task3 = ps_vec_bar_task3 * 14.5038;

nP = numel(ps_vec_bar_task3);

fprintf('Supply pressures considered: ');
fprintf('%d ', ps_vec_bar_task3);
fprintf('bar\n');

%  9.2 Select fixed cylinder

cyl_idx = 3;   % Rexroth CDH1 125/70

A1 = CylinderTable.ModelArea1_m2(cyl_idx);
A2 = CylinderTable.ModelArea2_m2(cyl_idx);

cyl_name = string(CylinderTable.Cylinder(cyl_idx));

% Stroke selected from Task 2
L_task3 = 1.0;     % [m]

V10 = A1 * L_task3/2;
V20 = A2 * L_task3/2;

fprintf('Selected cylinder: %s\n', cyl_name);
fprintf('Stroke L = %.3f m\n', L_task3);
fprintf('A1 = %.4e m^2, A2 = %.4e m^2\n', A1, A2);
fprintf('V10 = %.4e m^3, V20 = %.4e m^3\n', V10, V20);

%  9.3 Select fixed valve

selected_valve_task3 = '79-2XXX High - 100%';

valve_idx = find(strcmp(ValveTable.Case, selected_valve_task3));

if isempty(valve_idx)
    error('Selected valve not found in ValveTable.');
end

valve_name = string(ValveTable.Case(valve_idx));

% Reference valve data at approximately 210 bar / 3000 psi
f90_210 = ValveTable.f90_Hz(valve_idx);          % [Hz]
omega_210 = ValveTable.omega_v_rad_s(valve_idx); % [rad/s]
zeta_210 = ValveTable.zeta(valve_idx);
xv_max = ValveTable.xv_max_m(valve_idx);

fprintf('Selected valve: %s\n', valve_name);
fprintf('Reference f90 at 210 bar = %.2f Hz\n', f90_210);
fprintf('Reference omega_v at 210 bar = %.2f rad/s\n', omega_210);
fprintf('Reference zeta at 210 bar = %.4f\n', zeta_210);

%  9.4 Pressure correction factor for valve natural frequency 
% Fp_over_Fref is read from the MOOG pressure-response chart.
% Reference condition: p_s = 210 bar.

Fp_over_Fref = [ ...
    0.93;   % 180 bar
    1.00;   % 210 bar
    1.10;   % 250 bar
    1.20;   % 300 bar
    1.29];  % 350 bar

% Frequency corresponding to -90 deg phase lag for each pressure
f90_Hz_task3 = f90_210 .* Fp_over_Fref;

% Natural frequency [rad/s]
omega_v_task3 = 2*pi .* f90_Hz_task3;

%  9.5 Damping ratio from magnitude levels
A_dB_task3 = [ ...
    -1.95;    % 180 bar
    -2.00;    % 210 bar
    -2.75;    % 250 bar
    -3.25;    % 300 bar
    -4.00];   % 350 bar

% Once A_dB_task3 is filled:
zeta_task3 = 10.^(-A_dB_task3/20) ./ 2;

%  9.6 Task 3 parameter table

Task3ValvePressureTable = table( ...
    ps_vec_bar_task3(:), ...
    ps_vec_psi_task3(:), ...
    Fp_over_Fref(:), ...
    f90_Hz_task3(:), ...
    omega_v_task3(:), ...
    A_dB_task3(:), ...
    zeta_task3(:), ...
    'VariableNames', { ...
        'ps_bar', ...
        'ps_psi', ...
        'Fp_over_Fref', ...
        'f90_Hz', ...
        'omega_v_rad_s', ...
        'A_dB', ...
        'zeta'});

disp(' ');
disp('Task 3 Valve Parameters vs Pressure');
disp(Task3ValvePressureTable);

writetable(Task3ValvePressureTable, fullfile(data_part2b_path, 'part2b_task3_valve_pressure_parameters.csv'));

%  9.7 Task 3 - open-loop eigenvalue analysis vs supply pressure

disp(' ');
disp('');
disp('TASK 3 - OPEN-LOOP EIGENVALUES VS SUPPLY PRESSURE');
disp('');

Eig_P_cell  = cell(nP,1);
A_P_cell    = cell(nP,1);
Summary_P   = [];

% Representative operating spool opening for linearization
xv0 = 0.10 * xv_max;

fprintf('Linearization spool opening: xv0 = %.4e m (%.1f %% of xv,max)\n', ...
    xv0, 100*xv0/xv_max);

for iP = 1:nP

    ps_bar_i = ps_vec_bar_task3(iP);
    ps_i     = ps_vec_task3(iP);

    omega_v_i = omega_v_task3(iP);
    zeta_i    = zeta_task3(iP);

    % Static pressure estimate around balanced operating condition
    P10 = (ps_i + par.m*par.g/A1)/2;
    P20 = (ps_i - par.m*par.g/A2)/2;

    dp1_ref = ps_i - P10;
    dp2_ref = P20;

    % Pressure-dependent valve coefficients
    Kq1 = par.Cq * par.w * sqrt((2/par.rho) * dp1_ref);
    Kq2 = par.Cq * par.w * sqrt((2/par.rho) * dp2_ref);

    Kc1 = par.Cq * par.w * xv0 / (2 * sqrt(par.rho * dp1_ref));
    Kc2 = par.Cq * par.w * xv0 / (2 * sqrt(par.rho * dp2_ref));

    % Coupled open-loop state matrix
    % x = [Dp1; Dp2; Dxp; Dvp; Dxv; Dxv_dot]
    A_open_P = [ ...
        -par.beta*(Kc1 + Kc0)/V10,   par.beta*Kc0/V10,          0,   -par.beta*A1/V10,    par.beta*Kq1/V10,     0;
        -par.beta*Kc0/V20,          -par.beta*(Kc2 - Kc0)/V20,  0,    par.beta*A2/V20,   -par.beta*Kq2/V20,     0;
         0,                           0,                        0,    1,                  0,                    0;
         A1/par.m,                   -A2/par.m,                -par.Kf/par.m, -par.Df/par.m, 0,                 0;
         0,                           0,                        0,    0,                  0,                    1;
         0,                           0,                        0,    0,                 -omega_v_i^2,         -2*zeta_i*omega_v_i];

    lambda_P = eig(A_open_P);

    A_P_cell{iP}   = A_open_P;
    Eig_P_cell{iP} = lambda_P;

    fprintf('\n--- ps = %.1f bar | %s | %s ---\n', ps_bar_i, cyl_name, valve_name);
    fprintf('P10 = %.4f bar, P20 = %.4f bar\n', P10/1e5, P20/1e5);
    fprintf('dp1_ref = %.4f bar, dp2_ref = %.4f bar\n', dp1_ref/1e5, dp2_ref/1e5);
    fprintf('Kq1 = %.4e, Kq2 = %.4e [(m^3/s)/m]\n', Kq1, Kq2);
    fprintf('Kc1 = %.4e, Kc2 = %.4e [(m^3/s)/Pa]\n', Kc1, Kc2);
    fprintf('f90 = %.2f Hz, omega_v = %.4f rad/s, zeta = %.4f\n', ...
        f90_Hz_task3(iP), omega_v_i, zeta_i);

    for k = 1:numel(lambda_P)
        fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
            k, real(lambda_P(k)), imag(lambda_P(k)));
    end

    if any(real(lambda_P) >= 0)
        fprintf('WARNING: at least one eigenvalue has non-negative real part.\n');
    else
        fprintf('Stability check: stable open-loop linear model.\n');
    end

    for k = 1:numel(lambda_P)
        Summary_P = [Summary_P; ...
            iP, k, ...
            ps_bar_i, ps_vec_psi_task3(iP), ...
            P10, P20, dp1_ref, dp2_ref, ...
            xv0, ...
            Kq1, Kq2, Kc1, Kc2, ...
            f90_Hz_task3(iP), omega_v_i, zeta_i, ...
            real(lambda_P(k)), imag(lambda_P(k))];
    end
end

%  9.8 Task 3 summary table

Task3EigenTable = array2table(Summary_P, ...
    'VariableNames', { ...
    'PressureIndex', ...
    'EigenvalueIndex', ...
    'ps_bar', ...
    'ps_psi', ...
    'P10_Pa', ...
    'P20_Pa', ...
    'dp1_ref_Pa', ...
    'dp2_ref_Pa', ...
    'xv0_m', ...
    'Kq1', ...
    'Kq2', ...
    'Kc1', ...
    'Kc2', ...
    'f90_Hz', ...
    'omega_v_rad_s', ...
    'zeta', ...
    'Real_lambda_rad_s', ...
    'Imag_lambda_rad_s'});

disp(' ');
disp('Task 3 Eigenvalue Summary');
disp(Task3EigenTable);

writetable(Task3EigenTable, fullfile(data_part2b_path, 'part2b_task3_pressure_sweep_eigenvalue_analysis.csv'));

%  9.9 Plot - full pressure sweep 

fig_P_full = figure('Color','w');
hold on; box on;

P_colors = lines(nP);

for iP = 1:nP

    lambda_P = Eig_P_cell{iP};

    plot(real(lambda_P), imag(lambda_P), ...
        'o', ...
        'Color', P_colors(iP,:), ...
        'MarkerSize', 7, ...
        'LineWidth', 1.5, ...
        'DisplayName', sprintf('p_s = %d bar', ps_vec_bar_task3(iP)));

end

xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
title(sprintf('%s | %s', ...
    cyl_name, valve_name), 'Interpreter','none');

legend('Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',nP, 'Interpreter','tex');

file_P_full = fullfile(figure_path, 'fig_5_task3_pressure_sweep_eigenvalues_full.pdf');
exportgraphics(fig_P_full, file_P_full, 'ContentType','vector');

%  9.10 Plot - multiple zooms

fig_P_zoom = figure('Color','w');
tl = tiledlayout(2,2,'TileSpacing','compact','Padding','compact');

tl.Position(2) = 0.15;   
tl.Position(4) = 0.75;  

P_colors = lines(nP);

% Optional titles for the four zoom levels
zoom_titles = { ...
    'Zoom 1', ...
    'Zoom 2', ...
    'Zoom 3', ...
    'Zoom 4'};

%  FOUR SUBFIGURES

for iz = 1:4

    nexttile;
    hold on; box on;

    for iP = 1:nP

        lambda_P = Eig_P_cell{iP};

        plot(real(lambda_P), imag(lambda_P), ...
            'o', ...
            'Color', P_colors(iP,:), ...
            'MarkerSize', 7, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('p_s = %.1f bar', ps_vec_bar_task3(iP)));

    end

    xline(0,'b--','LineWidth',1.0,'HandleVisibility','off');
    yline(0,'b--','LineWidth',1.0,'HandleVisibility','off');

    %  Put your limits here
    if iz == 1
        xlim([-6 -5]);
        ylim([184 186]);

    elseif iz == 2
        xlim([-6 -5]);
        ylim([-186 -184]);

    elseif iz == 3
        xlim([-1.5 -0.5]);
        ylim([-0.5 0.5]);

    elseif iz == 4
        xlim([-0.02 -0.01]);
        ylim([-0.5 0.5]);
    end

    xlabel('Real(\lambda) [rad/s]', 'Interpreter','tex');
    ylabel('Imag(\lambda) [rad/s]', 'Interpreter','tex');
    title(zoom_titles{iz}, 'Interpreter','tex');

end

ax_leg = axes(fig_P_zoom, ...
    'Position',[0 0 1 1], ...
    'Visible','off');

hold(ax_leg,'on');

h_leg = gobjects(nP,1);
labels = cell(nP,1);

for iP = 1:nP

    h_leg(iP) = plot(ax_leg, NaN, NaN, 'o', ...
        'Color', P_colors(iP,:), ...
        'MarkerSize', 7, ...
        'LineWidth', 1.5);

    labels{iP} = sprintf('p_s = %d bar', ps_vec_bar_task3(iP));

end

lgd = legend(ax_leg, h_leg, labels, ...
    'Orientation','horizontal', ...
    'NumColumns',nP, ...
    'Interpreter','tex');

lgd.Box = 'on';
lgd.FontName = 'Courier New';
lgd.Units = 'normalized';

drawnow;

pos = lgd.Position;      

pos(1) = 0.5 - pos(3)/2; 
pos(2) = 0.02;           

lgd.Position = pos;

sgtitle(sprintf('%s | %s', ...
    cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_P_zoom = fullfile(figure_path, ...
    'fig_6_task3_pressure_sweep_eigenvalues_four_zooms.pdf');

exportgraphics(fig_P_zoom, file_P_zoom, 'ContentType','vector');

disp(' ');
disp('Task 3 Pressure Sweep Four-Zoom Figure Saved');
fprintf('%s\n', file_P_zoom);


%  9.11 Save Task 3 results

task3_data = struct();

task3_data.description = 'Task 3 - Influence of supply pressure on coupled cylinder-valve open-loop eigenvalues';

task3_data.selected_cylinder_index = cyl_idx;
task3_data.selected_cylinder_name  = cyl_name;
task3_data.selected_valve_name     = valve_name;

task3_data.L_task3 = L_task3;
task3_data.A1_m2   = A1;
task3_data.A2_m2   = A2;
task3_data.V10_m3  = V10;
task3_data.V20_m3  = V20;

task3_data.ps_vec_bar = ps_vec_bar_task3;
task3_data.ps_vec_Pa  = ps_vec_task3;

task3_data.ValvePressureTable = Task3ValvePressureTable;
task3_data.EigenTable         = Task3EigenTable;

task3_data.A_P_cell   = A_P_cell;
task3_data.Eig_P_cell = Eig_P_cell;

task3_data.xv0_m    = xv0;

task3_data.figures.full_map = file_P_full;
task3_data.figures.zoom_map = file_P_zoom;

task3_mat_file = fullfile(data_part2b_path, 'part2b_task3_pressure_sweep_eigenvalue_analysis.mat');
save(task3_mat_file, 'task3_data');

disp(' ');
disp('Task 3 Data Saved');
fprintf('%s\n', task3_mat_file);

disp(' ');
disp('Task 3 Figures Saved');
fprintf('%s\n', file_P_full);
fprintf('%s\n', file_P_zoom);


%% 10. Task 4A: linearized time response to step inputs
%  Linearized hydraulic cylinder + servovalve dynamics
%
%  State vector:
%      X = [Dp1; Dp2; Dxp; Dvp; Dxv; Dvv]
%
%  Linearized valve flows:
%      Dq1 = Kq1*Dxv - Kc1*Dp1
%      Dq2 = Kq2*Dxv + Kc2*Dp2
%
%  Pressure dynamics:
%      Dp1_dot = beta/V10 * ( Dq1 - A1*Dvp )
%      Dp2_dot = beta/V20 * (-Dq2 + A2*Dvp )
%
%  Step inputs:
%      5%, 40%, 90% of 10 V

disp(' ');
disp('');
disp('TASK 4A - LINEARIZED MODEL: STEP INPUT SIGNALS');
disp('');

%  10.1 User selection

ps_bar_task4 = 210;             % [bar]
ps_task4     = ps_bar_task4*1e5;

selected_cylinder_name = "Rexroth CGH1 125/70";
% "Rexroth CGH1 50/36"
% "Rexroth CGH1 80/45"
% "Rexroth CGH1 125/70"
% "Rexroth CGH1 160/110"
% "Rexroth CGH1 220/160"

selected_valve_name = "79-2XXX Standard - 10%";

% '79-1XXX Standard - 100%'
% '79-2XXX Standard - 10%'
% '79-2XXX High - 100%'

L_task4 = 1.5;                  % [m]

u_max  = 10;                    % [V]
u_perc = [5 40 90];             % [%]
u_vec  = (u_perc/100)*u_max;    % [V] = [0.5 4.0 9.0]

t_step = 1.0;                   % [s]
tspan  = [0 5];                 % [s]

%  10.2 Cylinder parameters

cyl_idx = find(strcmp(CylinderTable.Cylinder, selected_cylinder_name), 1);

if isempty(cyl_idx)
    error('Selected cylinder not found in CylinderTable.');
end

A1 = CylinderTable.ModelArea1_m2(cyl_idx);
A2 = CylinderTable.ModelArea2_m2(cyl_idx);

cyl_name = string(CylinderTable.Cylinder(cyl_idx));

V10 = A1*L_task4/2;
V20 = A2*L_task4/2;

fprintf('Cylinder: %s\n', cyl_name);
fprintf('A1 = %.6e m^2\n', A1);
fprintf('A2 = %.6e m^2\n', A2);
fprintf('L  = %.3f m\n', L_task4);
fprintf('V10 = %.6e m^3\n', V10);
fprintf('V20 = %.6e m^3\n', V20);

%  10.3 Valve parameters

ValveTable_all = part1b_data.tables.ParamTable;

valve_idx_all = find(strcmp(ValveTable_all.Case, selected_valve_name), 1);

if isempty(valve_idx_all)
    error('Selected valve not found in ValveTable_all.');
end

valve_name = string(ValveTable_all.Case(valve_idx_all));

par.omega_v = ValveTable_all.omega_v_rad_s(valve_idx_all);
par.zeta    = ValveTable_all.zeta(valve_idx_all);
par.k_v     = ValveTable_all.k_v_m_per_V(valve_idx_all);

xv_max_task4 = 10*par.k_v;

fprintf('Valve: %s\n', valve_name);
fprintf('omega_v = %.6f rad/s\n', par.omega_v);
fprintf('zeta    = %.6f\n', par.zeta);
fprintf('k_v     = %.6e m/V\n', par.k_v);
fprintf('xv,max  = %.3f um at 10 V\n', xv_max_task4*1e6);

%  10.4 Linearization point

P10 = (ps_task4 + par.m*par.g/A1)/2;
P20 = (ps_task4 - par.m*par.g/A2)/2;

xp0 = 0;
vp0 = 0;

xv0 = 0;
vv0 = 0;

force_res0 = A1*P10 - A2*P20 - par.Kf*xp0 - par.Df*vp0 - par.m*par.g;

fprintf('p_s  = %.3f bar\n', ps_bar_task4);
fprintf('P10  = %.3f bar\n', P10/1e5);
fprintf('P20  = %.3f bar\n', P20/1e5);
fprintf('xp0  = %.6f mm\n', xp0*1e3);
fprintf('vp0  = %.6f m/s\n', vp0);
fprintf('xv0  = %.6f um\n', xv0*1e6);
fprintf('vv0  = %.6f mm/s\n', vv0*1e3);
fprintf('Initial force residual = %.6e N\n', force_res0);

%  10.5 Linearized valve coefficients
%  The coefficients are evaluated around P10, P20.
%
%  If xv0_coeff = 0, then Kc1 = Kc2 = 0:
%      ideal zero-lapped valve at exact null.


xv0_coeff = 0.1*xv_max_task4;

dp1_ref = ps_task4 - P10;
dp2_ref = P20;

Kq1 = par.Cq*par.w*sqrt((2/par.rho)*dp1_ref);
Kq2 = par.Cq*par.w*sqrt((2/par.rho)*dp2_ref);

Kc1 = par.Cq*par.w*xv0_coeff/(2*sqrt(par.rho*dp1_ref));
Kc2 = par.Cq*par.w*xv0_coeff/(2*sqrt(par.rho*dp2_ref));

fprintf('xv0_coeff = %.6e m = %.3f um\n', xv0_coeff, xv0_coeff*1e6);
fprintf('dp1_ref   = %.6f bar\n', dp1_ref/1e5);
fprintf('dp2_ref   = %.6f bar\n', dp2_ref/1e5);
fprintf('Kq1       = %.6e [(m^3/s)/m]\n', Kq1);
fprintf('Kq2       = %.6e [(m^3/s)/m]\n', Kq2);
fprintf('Kc1       = %.6e [(m^3/s)/Pa]\n', Kc1);
fprintf('Kc2       = %.6e [(m^3/s)/Pa]\n', Kc2);

%  10.6 Linearized state-space model

A_lin = [ ...
    -par.beta*Kc1/V10,       0,                    0,   -par.beta*A1/V10,    par.beta*Kq1/V10,      0;
     0,                     -par.beta*Kc2/V20,     0,    par.beta*A2/V20,   -par.beta*Kq2/V20,      0;
     0,                      0,                    0,    1,                  0,                      0;
     A1/par.m,              -A2/par.m,            -par.Kf/par.m, -par.Df/par.m, 0,                   0;
     0,                      0,                    0,    0,                  0,                      1;
     0,                      0,                    0,    0,                 -par.omega_v^2,         -2*par.zeta*par.omega_v];

B_lin = [ ...
    0;
    0;
    0;
    0;
    0;
    par.omega_v^2*par.k_v];

lambda_lin = eig(A_lin);

for k = 1:numel(lambda_lin)
    fprintf('lambda_%d = %+12.4f %+12.4fi rad/s\n', ...
        k, real(lambda_lin(k)), imag(lambda_lin(k)));
end

if any(real(lambda_lin) >= 0)
    fprintf('WARNING: at least one eigenvalue has non-negative real part.\n');
else
    fprintf('Stability check: stable linearized open-loop model.\n');
end

%  10.7 Solver settings and valve flow capacity 

opts = odeset( ...
    'RelTol', 1e-7, ...
    'AbsTol', 1e-9);

colors = lines(numel(u_vec));

X0 = zeros(6,1);
Sim = struct([]);

%  Catalogue valve-flow capacity
%  MOOG 79 valve flow scaling:
%
%      Q = QN * sqrt(Delta p / Delta pN)
%
%  The catalogue curve is given for 100% command signal.
%  For each input amplitude, the available flow is scaled by u/u_max.
%
%  Here Delta p is taken consistently with the linearized model as the
%  minimum reference valve pressure drop between the two metering sides.

gpm_to_Lmin = 3.78541;
Pa_to_psi   = 1/6894.757;

QN_valve_gpm  = 30;        % selected nominal valve flow [gpm]
dpN_valve_psi = 1000;      % rated pressure drop for MOOG 79 Series [psi]

dp_valve_ref_Pa  = min(dp1_ref, dp2_ref);
dp_valve_ref_psi = dp_valve_ref_Pa * Pa_to_psi;

Qv_100_gpm  = QN_valve_gpm * sqrt(dp_valve_ref_psi/dpN_valve_psi);
Qv_100_Lmin = Qv_100_gpm * gpm_to_Lmin;

fprintf('Selected nominal valve flow QN      = %.3f gpm\n', QN_valve_gpm);
fprintf('Rated valve pressure drop Delta pN  = %.3f psi\n', dpN_valve_psi);
fprintf('Reference valve pressure drop       = %.3f bar = %.3f psi\n', ...
    dp_valve_ref_Pa/1e5, dp_valve_ref_psi);
fprintf('Valve flow at 100%% command Qv,100%%  = %.3f gpm = %.3f L/min\n', ...
    Qv_100_gpm, Qv_100_Lmin);

%  10.8 Time simulation loop

Sim = struct([]);

for i = 1:numel(u_vec)

    u_amp = u_vec(i);
    u_frac = abs(u_amp/u_max);

    % Available valve flow for this command amplitude
    Qv_i_gpm  = u_frac * Qv_100_gpm;
    Qv_i_Lmin = Qv_i_gpm * gpm_to_Lmin;
    Qv_i_m3s  = Qv_i_Lmin/60000;

    ode_fun = @(t,X) servo_hydraulic_linearized_ode( ...
        t, X, u_amp*(t >= t_step), A_lin, B_lin);

    [t,X] = ode15s(ode_fun, tspan, X0, opts);

    % State perturbations
    Dp1 = X(:,1);
    Dp2 = X(:,2);
    Dxp = X(:,3);
    Dvp = X(:,4);
    Dxv = X(:,5);
    Dvv = X(:,6);

    % Absolute physical variables
    p1 = P10 + Dp1;
    p2 = P20 + Dp2;
    xp = xp0 + Dxp;
    vp = vp0 + Dvp;
    xv = xv0 + Dxv;
    vv = vv0 + Dvv;

    % Linearized valve flows
    %
    % The model is written in perturbation form. Since the
    % selected reference valve flow is zero, q1 and q2 are the
    % required valve-flow histories for this linearized model.
    q1 = Kq1*Dxv - Kc1*Dp1;
    q2 = Kq2*Dxv + Kc2*Dp2;

    % Report quantities
    p1_max = max(p1);
    p2_max = max(p2);

    p1_min = min(p1);
    p2_min = min(p2);

    xp_max = max(xp);
    xp_min = min(xp);

    % Stroke achieved from the initial piston position
    stroke_pos_max = max(Dxp);
    stroke_neg_max = min(Dxp);
    stroke_abs_max = max(abs(Dxp));

    vp_abs_max = max(abs(vp));
    xv_abs_max = max(abs(xv));
    vv_abs_max = max(abs(vv));

    q1_abs_max = max(abs(q1));
    q2_abs_max = max(abs(q2));
    q_required = max(q1_abs_max, q2_abs_max);

    q_required_Lmin = q_required*60000;

    if q_required > 0
        flow_margin_percent = 100*(Qv_i_m3s - q_required)/q_required;
    else
        flow_margin_percent = NaN;
    end

    valve_sufficient = Qv_i_m3s >= q_required;

    % Physical stroke check
    xp_limit = L_task4/2;

    if stroke_abs_max > xp_limit
        warning(['Step %.0f%% exceeds the modelled physical half-stroke. ', ...
                 'max |Delta xp| = %.3f mm, limit = %.3f mm.'], ...
                 u_perc(i), stroke_abs_max*1e3, xp_limit*1e3);
    end

    % Console output

    fprintf('max p1(t)              = %.3f bar\n', p1_max/1e5);
    fprintf('max p2(t)              = %.3f bar\n', p2_max/1e5);
    fprintf('min p1(t)              = %.3f bar\n', p1_min/1e5);
    fprintf('min p2(t)              = %.3f bar\n', p2_min/1e5);

    fprintf('max xp(t)              = %.3f mm\n', xp_max*1e3);
    fprintf('min xp(t)              = %.3f mm\n', xp_min*1e3);
    fprintf('max Delta xp(t)        = %.3f mm\n', stroke_pos_max*1e3);
    fprintf('min Delta xp(t)        = %.3f mm\n', stroke_neg_max*1e3);
    fprintf('max |Delta xp(t)|      = %.3f mm\n', stroke_abs_max*1e3);

    fprintf('max |vp(t)|            = %.3f mm/s\n', vp_abs_max*1e3);
    fprintf('max |xv(t)|            = %.3f um\n', xv_abs_max*1e6);
    fprintf('max |vv(t)|            = %.3f mm/s\n', vv_abs_max*1e3);

    fprintf('max |q1(t)|            = %.3f L/min\n', q1_abs_max*60000);
    fprintf('max |q2(t)|            = %.3f L/min\n', q2_abs_max*60000);
    fprintf('required max flow      = %.3f L/min\n', q_required_Lmin);

    fprintf('valve flow Qv,100%%     = %.3f L/min\n', Qv_100_Lmin);
    fprintf('valve flow Qv,%.0f%%      = %.3f L/min\n', u_perc(i), Qv_i_Lmin);
    fprintf('flow margin            = %.3f %%\n', flow_margin_percent);

    if valve_sufficient
        fprintf('flow check             = OK, valve flow is sufficient\n');
    else
        fprintf('flow check             = NOT OK, valve flow is insufficient\n');
    end

    % Store simulation data
    Sim(i).u_percent = u_perc(i);
    Sim(i).u_amp     = u_amp;
    Sim(i).u_frac    = u_frac;

    Sim(i).t = t;
    Sim(i).X = X;

    Sim(i).Dp1 = Dp1;
    Sim(i).Dp2 = Dp2;
    Sim(i).Dxp = Dxp;
    Sim(i).Dvp = Dvp;
    Sim(i).Dxv = Dxv;
    Sim(i).Dvv = Dvv;

    Sim(i).p1 = p1;
    Sim(i).p2 = p2;
    Sim(i).xp = xp;
    Sim(i).vp = vp;
    Sim(i).xv = xv;
    Sim(i).vv = vv;

    Sim(i).q1 = q1;
    Sim(i).q2 = q2;

    % Backward-compatible names
    Sim(i).Dq1 = q1;
    Sim(i).Dq2 = q2;

    % Store valve capacity
    Sim(i).ValveFlow.QN_gpm = QN_valve_gpm;
    Sim(i).ValveFlow.dpN_psi = dpN_valve_psi;
    Sim(i).ValveFlow.dp_ref_Pa = dp_valve_ref_Pa;
    Sim(i).ValveFlow.dp_ref_psi = dp_valve_ref_psi;

    Sim(i).ValveFlow.Qv_100_gpm = Qv_100_gpm;
    Sim(i).ValveFlow.Qv_100_Lmin = Qv_100_Lmin;

    Sim(i).ValveFlow.Qv_input_gpm = Qv_i_gpm;
    Sim(i).ValveFlow.Qv_input_Lmin = Qv_i_Lmin;
    Sim(i).ValveFlow.Qv_input_m3s = Qv_i_m3s;

    Sim(i).ValveFlow.flow_margin_percent = flow_margin_percent;
    Sim(i).ValveFlow.sufficient = valve_sufficient;

    % Store report metrics
    Sim(i).Metrics.p1_max = p1_max;
    Sim(i).Metrics.p2_max = p2_max;
    Sim(i).Metrics.p1_min = p1_min;
    Sim(i).Metrics.p2_min = p2_min;

    Sim(i).Metrics.xp_max = xp_max;
    Sim(i).Metrics.xp_min = xp_min;

    Sim(i).Metrics.stroke_pos_max = stroke_pos_max;
    Sim(i).Metrics.stroke_neg_max = stroke_neg_max;
    Sim(i).Metrics.stroke_abs_max = stroke_abs_max;

    Sim(i).Metrics.vp_abs_max = vp_abs_max;
    Sim(i).Metrics.xv_abs_max = xv_abs_max;
    Sim(i).Metrics.vv_abs_max = vv_abs_max;

    Sim(i).Metrics.q1_abs_max = q1_abs_max;
    Sim(i).Metrics.q2_abs_max = q2_abs_max;
    Sim(i).Metrics.q_required = q_required;

end

% 10.10  Summary table

Input_percent = zeros(numel(Sim),1);
Input_V       = zeros(numel(Sim),1);

Max_p1_bar = zeros(numel(Sim),1);
Max_p2_bar = zeros(numel(Sim),1);
Min_p1_bar = zeros(numel(Sim),1);
Min_p2_bar = zeros(numel(Sim),1);

Max_xp_mm = zeros(numel(Sim),1);
Min_xp_mm = zeros(numel(Sim),1);

Max_Delta_xp_mm     = zeros(numel(Sim),1);
Min_Delta_xp_mm     = zeros(numel(Sim),1);
Max_abs_Delta_xp_mm = zeros(numel(Sim),1);

Max_abs_vp_mm_s = zeros(numel(Sim),1);
Max_abs_xv_um   = zeros(numel(Sim),1);
Max_abs_vv_mm_s = zeros(numel(Sim),1);

Max_abs_q1_L_min    = zeros(numel(Sim),1);
Max_abs_q2_L_min    = zeros(numel(Sim),1);
Required_flow_L_min = zeros(numel(Sim),1);

Qv_100_L_min        = zeros(numel(Sim),1);
Qv_input_L_min      = zeros(numel(Sim),1);
Flow_margin_percent = zeros(numel(Sim),1);
Valve_sufficient    = false(numel(Sim),1);

for i = 1:numel(Sim)

    Input_percent(i) = Sim(i).u_percent;
    Input_V(i)       = Sim(i).u_amp;

    Max_p1_bar(i) = Sim(i).Metrics.p1_max/1e5;
    Max_p2_bar(i) = Sim(i).Metrics.p2_max/1e5;
    Min_p1_bar(i) = Sim(i).Metrics.p1_min/1e5;
    Min_p2_bar(i) = Sim(i).Metrics.p2_min/1e5;

    Max_xp_mm(i) = Sim(i).Metrics.xp_max*1e3;
    Min_xp_mm(i) = Sim(i).Metrics.xp_min*1e3;

    Max_Delta_xp_mm(i)     = Sim(i).Metrics.stroke_pos_max*1e3;
    Min_Delta_xp_mm(i)     = Sim(i).Metrics.stroke_neg_max*1e3;
    Max_abs_Delta_xp_mm(i) = Sim(i).Metrics.stroke_abs_max*1e3;

    Max_abs_vp_mm_s(i) = Sim(i).Metrics.vp_abs_max*1e3;
    Max_abs_xv_um(i)   = Sim(i).Metrics.xv_abs_max*1e6;
    Max_abs_vv_mm_s(i) = Sim(i).Metrics.vv_abs_max*1e3;

    Max_abs_q1_L_min(i) = Sim(i).Metrics.q1_abs_max*60000;
    Max_abs_q2_L_min(i) = Sim(i).Metrics.q2_abs_max*60000;
    Required_flow_L_min(i) = Sim(i).Metrics.q_required*60000;

    Qv_100_L_min(i)        = Sim(i).ValveFlow.Qv_100_Lmin;
    Qv_input_L_min(i)      = Sim(i).ValveFlow.Qv_input_Lmin;
    Flow_margin_percent(i) = Sim(i).ValveFlow.flow_margin_percent;
    Valve_sufficient(i)    = Sim(i).ValveFlow.sufficient;

end

Task4A_SummaryTable = table( ...
    Input_percent, ...
    Input_V, ...
    Max_p1_bar, ...
    Max_p2_bar, ...
    Max_abs_Delta_xp_mm, ...
    Required_flow_L_min, ...
    Qv_100_L_min, ...
    Qv_input_L_min, ...
    Flow_margin_percent, ...
    Valve_sufficient, ...
    Max_abs_q1_L_min, ...
    Max_abs_q2_L_min, ...
    Min_p1_bar, ...
    Min_p2_bar, ...
    Max_Delta_xp_mm, ...
    Min_Delta_xp_mm, ...
    Max_xp_mm, ...
    Min_xp_mm, ...
    Max_abs_vp_mm_s, ...
    Max_abs_xv_um, ...
    Max_abs_vv_mm_s, ...
    'VariableNames', { ...
        'Input_percent', ...
        'Input_V', ...
        'Max_p1_bar', ...
        'Max_p2_bar', ...
        'Max_abs_Delta_xp_mm', ...
        'Required_flow_L_min', ...
        'Valve_flow_100_percent_L_min', ...
        'Valve_flow_input_L_min', ...
        'Flow_margin_percent', ...
        'Valve_sufficient', ...
        'Max_abs_q1_L_min', ...
        'Max_abs_q2_L_min', ...
        'Min_p1_bar', ...
        'Min_p2_bar', ...
        'Max_Delta_xp_mm', ...
        'Min_Delta_xp_mm', ...
        'Max_xp_mm', ...
        'Min_xp_mm', ...
        'Max_abs_vp_mm_s', ...
        'Max_abs_xv_um', ...
        'Max_abs_vv_mm_s' ...
    });

disp(' ');
disp('Task 4A Step Response Summary');
disp(Task4A_SummaryTable);

writetable(Task4A_SummaryTable, fullfile(data_part2b_path, 'part2b_task4A_linearized_step_response_summary.csv'));

%  10.11 Plot - state response 

fig_states = figure('Color','w');
tl1 = tiledlayout(3,2,'TileSpacing','compact','Padding','compact');

tl1.Position(2) = 0.15;   
tl1.Position(4) = 0.75;  

for i = 1:numel(Sim)

    t = Sim(i).t;
    c = colors(i,:);

    nexttile(1); hold on; box on;
    plot(t, Sim(i).Dp1/1e5, '-', 'Color', c, 'LineWidth', 1.5);

    nexttile(2); hold on; box on;
    plot(t, Sim(i).Dp2/1e5, '-', 'Color', c, 'LineWidth', 1.5);

    nexttile(3); hold on; box on;
    plot(t, Sim(i).Dxp*1e3, '-', 'Color', c, 'LineWidth', 1.5);
    yline(xp_limit*1e3, 'r--', ...
        'LineWidth', 1.0, ...
        'HandleVisibility','off');

    nexttile(4); hold on; box on;
    plot(t, Sim(i).vp, '-', 'Color', c, 'LineWidth', 1.5);

    nexttile(5); hold on; box on;
    plot(t, Sim(i).xv*1e3, '-', 'Color', c, 'LineWidth', 1.5);

    nexttile(6); hold on; box on;
    plot(t, Sim(i).vv, '-', 'Color', c, 'LineWidth', 1.5);

end

nexttile(1);
xlabel('Time [s]');
ylabel('\Delta p_1 [bar]', 'Interpreter','tex');
title('Pressure in chamber 1', 'Interpreter','tex');

nexttile(2);
xlabel('Time [s]');
ylabel('\Delta p_2 [bar]', 'Interpreter','tex');
title('Pressure in chamber 2', 'Interpreter','tex');

nexttile(3);
xlabel('Time [s]');
ylabel('\Delta x_p [mm]', 'Interpreter','tex');
title('Piston position', 'Interpreter','tex');

nexttile(4);
xlabel('Time [s]');
ylabel('v_p [m/s]', 'Interpreter','tex');
title('Piston velocity', 'Interpreter','tex');

nexttile(5);
xlabel('Time [s]');
ylabel('x_v [mm]', 'Interpreter','tex');
title('Valve spool displacement', 'Interpreter','tex');

nexttile(6);
xlabel('Time [s]');
ylabel('v_v [m/s]', 'Interpreter','tex');
title('Valve spool velocity', 'Interpreter','tex');

ax_leg1 = axes('Position',[0 0.05 1 1],'Visible','off');
hold(ax_leg1,'on');

h_leg = gobjects(numel(Sim),1);
labels = cell(numel(Sim),1);

for i = 1:numel(Sim)
    h_leg(i) = plot(ax_leg1, NaN, NaN, '-', ...
        'Color', colors(i,:), ...
        'LineWidth', 1.8);

    labels{i} = sprintf('u = %.1f V (%d%%)', ...
        Sim(i).u_amp, Sim(i).u_percent);
end

lgd = legend(ax_leg1, h_leg, labels, ...
    'Orientation','horizontal', ...
    'Location','southoutside', ...
    'NumColumns',numel(Sim), ...
    'Interpreter','tex');

lgd.Box = 'on';
lgd.FontName = 'Courier New';

sgtitle(sprintf('Linearized response to step input | p_s = %d bar | %s | %s', ...
    ps_bar_task4, cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_states = fullfile(figure_path, 'fig_7_task4A_linearized_step_states.pdf');
exportgraphics(fig_states, file_states, 'ContentType','vector');

disp(' ');
disp('Task 4A Linearized State Figure Saved');
fprintf('%s\n', file_states);


%  10.12 Plot - required and available valve flows

fig_flows = figure('Color','w');
tl2 = tiledlayout(1,3,'TileSpacing','compact','Padding','compact');

for i = 1:numel(Sim)

    nexttile(i);
    hold on; box on;

    plot(Sim(i).t, Sim(i).q1*60000, '-', ...
        'Color', colors(1,:), ...
        'LineWidth', 1.5, ...
        'HandleVisibility','off');

    plot(Sim(i).t, Sim(i).q2*60000, '--', ...
        'Color', colors(2,:), ...
        'LineWidth', 1.5, ...
        'HandleVisibility','off');

    yline(Sim(i).Metrics.q_required*60000, 'k:', ...
        'LineWidth', 1.2, ...
        'HandleVisibility','off');

    yline(Sim(i).ValveFlow.Qv_input_Lmin, 'r-.', ...
        'LineWidth', 1.3, ...
        'HandleVisibility','off');

    xlabel('Time [s]');
    ylabel('Flow [L/min]');
    title(sprintf('u = %.1f V (%d%%)', Sim(i).u_amp, Sim(i).u_percent), ...
        'Interpreter','tex');
    

end

tl2.Position(2) = 0.17;
tl2.Position(4) = 0.72;

ax_leg = axes(fig_flows, ...
    'Position',[0 0 1 1], ...
    'Visible','off');

hold(ax_leg,'on');

h_leg = gobjects(4,1);

h_leg(1) = plot(ax_leg, NaN, NaN, '-', ...
    'Color', colors(1,:), ...
    'LineWidth', 1.5);

h_leg(2) = plot(ax_leg, NaN, NaN, '--', ...
    'Color', colors(2,:), ...
    'LineWidth', 1.5);

h_leg(3) = plot(ax_leg, NaN, NaN, 'k:', ...
    'LineWidth', 1.2);

h_leg(4) = plot(ax_leg, NaN, NaN, 'r-.', ...
    'LineWidth', 1.3);

labels = { ...
    'q_1 required', ...
    'q_2 required', ...
    'required max flow', ...
    'available valve flow'};

lgd = legend(ax_leg, h_leg, labels, ...
    'Location','southoutside', ...
    'Orientation','horizontal', ...
    'NumColumns',4, ...
    'Interpreter','tex');

lgd.Box = 'on';
lgd.FontName = 'Courier New';

drawnow;
lgd.Units = 'normalized';

pos = lgd.Position;
pos(1) = 0.5 - pos(3)/2;   
pos(2) = 0.035;            
lgd.Position = pos;

sgtitle(sprintf('Cylinder & valve flow | p_s = %d bar | %s | %s', ...
    ps_bar_task4, cyl_name, valve_name), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

file_flows = fullfile(figure_path, 'fig_8_task4A_linearized_step_flows.pdf');
exportgraphics(fig_flows, file_flows, 'ContentType','vector');

disp(' ');
disp('Task 4A Linearized Flow Figure Saved');
fprintf('%s\n', file_flows);

%  10.13 Save Task 4A results

task4A_linearized_data = struct();

task4A_linearized_data.description = ...
    'Task 4A - Linearized response of hydraulic cylinder coupled to servo valve under step inputs';

task4A_linearized_data.ps_bar = ps_bar_task4;
task4A_linearized_data.ps_Pa  = ps_task4;

task4A_linearized_data.cylinder = cyl_name;
task4A_linearized_data.valve    = valve_name;

task4A_linearized_data.A1 = A1;
task4A_linearized_data.A2 = A2;
task4A_linearized_data.L_task4 = L_task4;
task4A_linearized_data.V10 = V10;
task4A_linearized_data.V20 = V20;

task4A_linearized_data.P10 = P10;
task4A_linearized_data.P20 = P20;
task4A_linearized_data.xp0 = xp0;
task4A_linearized_data.vp0 = vp0;

task4A_linearized_data.xv0 = xv0;
task4A_linearized_data.vv0 = vv0;
task4A_linearized_data.xv0_coeff = xv0_coeff;

task4A_linearized_data.Kq1 = Kq1;
task4A_linearized_data.Kq2 = Kq2;
task4A_linearized_data.Kc1 = Kc1;
task4A_linearized_data.Kc2 = Kc2;

task4A_linearized_data.A_lin = A_lin;
task4A_linearized_data.B_lin = B_lin;
task4A_linearized_data.eigenvalues = lambda_lin;

task4A_linearized_data.u_vec = u_vec;
task4A_linearized_data.u_percent = u_perc;
task4A_linearized_data.t_step = t_step;
task4A_linearized_data.tspan = tspan;

task4A_linearized_data.valve_flow.QN_gpm = QN_valve_gpm;
task4A_linearized_data.valve_flow.dpN_psi = dpN_valve_psi;
task4A_linearized_data.valve_flow.dp_ref_Pa = dp_valve_ref_Pa;
task4A_linearized_data.valve_flow.dp_ref_psi = dp_valve_ref_psi;
task4A_linearized_data.valve_flow.Qv_100_gpm = Qv_100_gpm;
task4A_linearized_data.valve_flow.Qv_100_Lmin = Qv_100_Lmin;

task4A_linearized_data.par = par;
task4A_linearized_data.Sim = Sim;
task4A_linearized_data.SummaryTable = Task4A_SummaryTable;

task4A_linearized_data.figure.states = file_states;
task4A_linearized_data.figure.flows  = file_flows;

file_task4A_mat = fullfile(data_part2b_path, ...
    'part2b_task4A_linearized_step_response.mat');

save(file_task4A_mat, 'task4A_linearized_data');

disp(' ');
disp('Task 4A Linearized Data Saved');
fprintf('%s\n', file_task4A_mat);


%% 11. Task 4B: linearized time response to sinusoidal inputs
%  Linearized hydraulic cylinder + servovalve dynamics
%
%  State vector:
%      X = [Dp1; Dp2; Dxp; Dvp; Dxv; Dvv]
%
%  Sinusoidal inputs:
%      u(t) = u_amp sin(2*pi*f*t)
%
%  Amplitudes:
%      5%, 40%, 90% of 10 V
%
%  Frequencies:
%      0.5 Hz, 5 Hz, 10 Hz, 20 Hz, 50 Hz,
%      and 90% of the servovalve natural frequency

disp(' ');
disp('');
disp('TASK 4B - LINEARIZED MODEL: SINUSOIDAL INPUT SIGNALS');
disp('');

%  11.1 Sinusoidal input settings

tspan_sin = [0 5];       % [s]
X0_sin    = zeros(6,1);

% Frequency list [Hz]
f_fixed_Hz = [0.5 5 10 20 50];

% 90% of servovalve natural frequency.
% par.omega_v is in rad/s, therefore f_v = omega_v/(2*pi).
f90_omega_v_Hz = 0.90 * par.omega_v/(2*pi);

f_vec_Hz = [f_fixed_Hz f90_omega_v_Hz];

f_labels = { ...
    '0p5Hz', ...
    '5Hz', ...
    '10Hz', ...
    '20Hz', ...
    '50Hz', ...
    '90omega_v'};

nFreq = numel(f_vec_Hz);
nAmp  = numel(u_vec);

colors_amp = lines(nAmp);

for jf = 1:nFreq
    fprintf('Case %d: f = %.6f Hz\n', jf, f_vec_Hz(jf));
end

fprintf('omega_v       = %.6f rad/s\n', par.omega_v);
fprintf('f_v           = %.6f Hz\n', par.omega_v/(2*pi));
fprintf('0.9*f_v       = %.6f Hz\n', f90_omega_v_Hz);

%  11.2 Preallocate storage

Sim4B = struct([]);

row_counter = 0;

Summary4B_freq_Hz               = [];
Summary4B_input_percent         = [];
Summary4B_input_V               = [];

Summary4B_Max_p1_bar            = [];
Summary4B_Max_p2_bar            = [];
Summary4B_Min_p1_bar            = [];
Summary4B_Min_p2_bar            = [];

Summary4B_Max_xp_mm             = [];
Summary4B_Min_xp_mm             = [];
Summary4B_Max_abs_Delta_xp_mm   = [];

Summary4B_Max_abs_vp_mm_s       = [];
Summary4B_Max_abs_xv_um         = [];
Summary4B_Max_abs_vv_mm_s       = [];

Summary4B_Max_abs_q1_L_min      = [];
Summary4B_Max_abs_q2_L_min      = [];
Summary4B_Required_flow_L_min   = [];

Summary4B_Qv_100_L_min          = [];
Summary4B_Qv_input_L_min        = [];
Summary4B_Flow_margin_percent   = [];
Summary4B_Valve_sufficient      = [];

%  11.3 Loop over frequency cases

for jf = 1:nFreq

    f_Hz = f_vec_Hz(jf);
    omega_in = 2*pi*f_Hz;

    fprintf('TASK 4B SINUSOIDAL CASE: f = %.6f Hz\n', f_Hz);

    Sim4B(jf).frequency_Hz = f_Hz;
    Sim4B(jf).omega_input_rad_s = omega_in;
    Sim4B(jf).AmplitudeCases = struct([]);

    % Simulation loop for the three amplitudes
    for i = 1:nAmp

        u_amp  = u_vec(i);
        u_frac = abs(u_amp/u_max);

        % Available valve flow for this command amplitude
        Qv_i_gpm  = u_frac * Qv_100_gpm;
        Qv_i_Lmin = Qv_i_gpm * gpm_to_Lmin;
        Qv_i_m3s  = Qv_i_Lmin/60000;

        % Sinusoidal input
        u_fun = @(t) u_amp * sin(omega_in*t);

        ode_fun = @(t,X) servo_hydraulic_linearized_ode( ...
            t, X, u_fun(t), A_lin, B_lin);

        [t,X] = ode15s(ode_fun, tspan_sin, X0_sin, opts);

        % State perturbations
        Dp1 = X(:,1);
        Dp2 = X(:,2);
        Dxp = X(:,3);
        Dvp = X(:,4);
        Dxv = X(:,5);
        Dvv = X(:,6);

        % Absolute physical variables
        p1 = P10 + Dp1;
        p2 = P20 + Dp2;
        xp = xp0 + Dxp;
        vp = vp0 + Dvp;
        xv = xv0 + Dxv;
        vv = vv0 + Dvv;

        u_t = u_amp * sin(omega_in*t);

        % Linearized valve flows
        q1 = Kq1*Dxv - Kc1*Dp1;
        q2 = Kq2*Dxv + Kc2*Dp2;

        % Report quantities
        p1_max = max(p1);
        p2_max = max(p2);

        p1_min = min(p1);
        p2_min = min(p2);

        xp_max = max(xp);
        xp_min = min(xp);

        stroke_abs_max = max(abs(Dxp));

        vp_abs_max = max(abs(vp));
        xv_abs_max = max(abs(xv));
        vv_abs_max = max(abs(vv));

        q1_abs_max = max(abs(q1));
        q2_abs_max = max(abs(q2));
        q_required = max(q1_abs_max, q2_abs_max);

        q_required_Lmin = q_required*60000;

        if q_required > 0
            flow_margin_percent = 100*(Qv_i_m3s - q_required)/q_required;
        else
            flow_margin_percent = NaN;
        end

        valve_sufficient = Qv_i_m3s >= q_required;

        % Physical stroke check
        xp_limit = L_task4/2;

        if stroke_abs_max > xp_limit
            warning(['Sinusoidal input %.0f%% at f = %.3f Hz exceeds ', ...
                     'the modelled physical half-stroke. ', ...
                     'max |Delta xp| = %.3f mm, limit = %.3f mm.'], ...
                     u_perc(i), f_Hz, stroke_abs_max*1e3, xp_limit*1e3);
        end

        % Console output
        fprintf('\n--- f = %.6f Hz | amplitude %.0f%%: u_amp = %.3f V ---\n', ...
            f_Hz, u_perc(i), u_amp);
        
        fprintf('max p1(t)              = %.3f bar\n', p1_max/1e5);
        fprintf('max p2(t)              = %.3f bar\n', p2_max/1e5);
        fprintf('min p1(t)              = %.3f bar\n', p1_min/1e5);
        fprintf('min p2(t)              = %.3f bar\n', p2_min/1e5);

        fprintf('max xp(t)              = %.3f mm\n', xp_max*1e3);
        fprintf('min xp(t)              = %.3f mm\n', xp_min*1e3);
        fprintf('max |Delta xp(t)|      = %.3f mm\n', stroke_abs_max*1e3);

        fprintf('max |vp(t)|            = %.3f mm/s\n', vp_abs_max*1e3);
        fprintf('max |xv(t)|            = %.3f um\n', xv_abs_max*1e6);
        fprintf('max |vv(t)|            = %.3f mm/s\n', vv_abs_max*1e3);

        fprintf('max |q1(t)|            = %.3f L/min\n', q1_abs_max*60000);
        fprintf('max |q2(t)|            = %.3f L/min\n', q2_abs_max*60000);
        fprintf('required max flow      = %.3f L/min\n', q_required_Lmin);

        fprintf('valve flow Qv,100%%     = %.3f L/min\n', Qv_100_Lmin);
        fprintf('valve flow Qv,%.0f%%      = %.3f L/min\n', u_perc(i), Qv_i_Lmin);
        fprintf('flow margin            = %.3f %%\n', flow_margin_percent);

        if valve_sufficient
            fprintf('flow check             = OK, valve flow is sufficient\n');
        else
            fprintf('flow check             = NOT OK, valve flow is insufficient\n');
        end

        % Store simulation data
        Sim4B(jf).AmplitudeCases(i).u_percent = u_perc(i);
        Sim4B(jf).AmplitudeCases(i).u_amp     = u_amp;
        Sim4B(jf).AmplitudeCases(i).u_frac    = u_frac;

        Sim4B(jf).AmplitudeCases(i).t = t;
        Sim4B(jf).AmplitudeCases(i).X = X;
        Sim4B(jf).AmplitudeCases(i).u_t = u_t;

        Sim4B(jf).AmplitudeCases(i).Dp1 = Dp1;
        Sim4B(jf).AmplitudeCases(i).Dp2 = Dp2;
        Sim4B(jf).AmplitudeCases(i).Dxp = Dxp;
        Sim4B(jf).AmplitudeCases(i).Dvp = Dvp;
        Sim4B(jf).AmplitudeCases(i).Dxv = Dxv;
        Sim4B(jf).AmplitudeCases(i).Dvv = Dvv;

        Sim4B(jf).AmplitudeCases(i).p1 = p1;
        Sim4B(jf).AmplitudeCases(i).p2 = p2;
        Sim4B(jf).AmplitudeCases(i).xp = xp;
        Sim4B(jf).AmplitudeCases(i).vp = vp;
        Sim4B(jf).AmplitudeCases(i).xv = xv;
        Sim4B(jf).AmplitudeCases(i).vv = vv;

        Sim4B(jf).AmplitudeCases(i).q1 = q1;
        Sim4B(jf).AmplitudeCases(i).q2 = q2;

        Sim4B(jf).AmplitudeCases(i).ValveFlow.Qv_100_Lmin = Qv_100_Lmin;
        Sim4B(jf).AmplitudeCases(i).ValveFlow.Qv_input_Lmin = Qv_i_Lmin;
        Sim4B(jf).AmplitudeCases(i).ValveFlow.Qv_input_m3s = Qv_i_m3s;
        Sim4B(jf).AmplitudeCases(i).ValveFlow.flow_margin_percent = flow_margin_percent;
        Sim4B(jf).AmplitudeCases(i).ValveFlow.sufficient = valve_sufficient;

        Sim4B(jf).AmplitudeCases(i).Metrics.p1_max = p1_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.p2_max = p2_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.p1_min = p1_min;
        Sim4B(jf).AmplitudeCases(i).Metrics.p2_min = p2_min;

        Sim4B(jf).AmplitudeCases(i).Metrics.xp_max = xp_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.xp_min = xp_min;
        Sim4B(jf).AmplitudeCases(i).Metrics.stroke_abs_max = stroke_abs_max;

        Sim4B(jf).AmplitudeCases(i).Metrics.vp_abs_max = vp_abs_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.xv_abs_max = xv_abs_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.vv_abs_max = vv_abs_max;

        Sim4B(jf).AmplitudeCases(i).Metrics.q1_abs_max = q1_abs_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.q2_abs_max = q2_abs_max;
        Sim4B(jf).AmplitudeCases(i).Metrics.q_required = q_required;

        % Store summary-table row
        row_counter = row_counter + 1;

        Summary4B_freq_Hz(row_counter,1)            = f_Hz;
        Summary4B_input_percent(row_counter,1)      = u_perc(i);
        Summary4B_input_V(row_counter,1)            = u_amp;

        Summary4B_Max_p1_bar(row_counter,1)         = p1_max/1e5;
        Summary4B_Max_p2_bar(row_counter,1)         = p2_max/1e5;
        Summary4B_Min_p1_bar(row_counter,1)         = p1_min/1e5;
        Summary4B_Min_p2_bar(row_counter,1)         = p2_min/1e5;

        Summary4B_Max_xp_mm(row_counter,1)          = xp_max*1e3;
        Summary4B_Min_xp_mm(row_counter,1)          = xp_min*1e3;
        Summary4B_Max_abs_Delta_xp_mm(row_counter,1)= stroke_abs_max*1e3;

        Summary4B_Max_abs_vp_mm_s(row_counter,1)    = vp_abs_max*1e3;
        Summary4B_Max_abs_xv_um(row_counter,1)      = xv_abs_max*1e6;
        Summary4B_Max_abs_vv_mm_s(row_counter,1)    = vv_abs_max*1e3;

        Summary4B_Max_abs_q1_L_min(row_counter,1)   = q1_abs_max*60000;
        Summary4B_Max_abs_q2_L_min(row_counter,1)   = q2_abs_max*60000;
        Summary4B_Required_flow_L_min(row_counter,1)= q_required_Lmin;

        Summary4B_Qv_100_L_min(row_counter,1)       = Qv_100_Lmin;
        Summary4B_Qv_input_L_min(row_counter,1)     = Qv_i_Lmin;
        Summary4B_Flow_margin_percent(row_counter,1)= flow_margin_percent;
        Summary4B_Valve_sufficient(row_counter,1)   = valve_sufficient;

    end

    % Plot 1 - states for current frequency
    
    fig_num_states = 9 + 2*(jf-1);
    fig_num_flows  = fig_num_states + 1;
    
    fig_states_4B = figure('Color','w');
    tl_states_4B = tiledlayout(3,1,'TileSpacing','compact','Padding','compact');
    
    for i = 1:nAmp
    
        S = Sim4B(jf).AmplitudeCases(i);
        c = colors_amp(i,:);
    
        nexttile(1); hold on; box on;
        plot(S.t, S.Dp1/1e5, '-', ...
            'Color', c, ...
            'LineWidth', 1.4, ...
            'HandleVisibility','off');
    
        nexttile(2); hold on; box on;
        plot(S.t, S.Dp2/1e5, '-', ...
            'Color', c, ...
            'LineWidth', 1.4, ...
            'HandleVisibility','off');
    
        nexttile(3); hold on; box on;
        plot(S.t, S.Dxp*1e3, '-', ...
            'Color', c, ...
            'LineWidth', 1.4, ...
            'HandleVisibility','off');
    
    end
    
    nexttile(1);
    xlabel('Time [s]');
    ylabel('\Delta p_1 [bar]', 'Interpreter','tex');
    title('Pressure in chamber 1', 'Interpreter','tex');
    
    nexttile(2);
    xlabel('Time [s]');
    ylabel('\Delta p_2 [bar]', 'Interpreter','tex');
    title('Pressure in chamber 2', 'Interpreter','tex');
    
    nexttile(3);
    xlabel('Time [s]');
    ylabel('\Delta x_p [mm]', 'Interpreter','tex');
    title('Piston position', 'Interpreter','tex');
    
    tl_states_4B.Position(2) = 0.16;
    tl_states_4B.Position(4) = 0.74;
    
    ax_leg_states_4B = axes(fig_states_4B, ...
        'Position',[0 0 1 1], ...
        'Visible','off');
    
    hold(ax_leg_states_4B,'on');
    
    h_leg_states = gobjects(nAmp,1);
    labels_states = cell(nAmp,1);
    
    for i = 1:nAmp
    
        h_leg_states(i) = plot(ax_leg_states_4B, NaN, NaN, '-', ...
            'Color', colors_amp(i,:), ...
            'LineWidth', 1.8);
    
        labels_states{i} = sprintf('u(t) = %.1f V \\cdot sin(2\\pi \\cdot %.2f t)', ...
    u_vec(i), f_Hz);
    
    end
    
    lgd_states = legend(ax_leg_states_4B, h_leg_states, labels_states, ...
        'Orientation','horizontal', ...
        'Location','southoutside', ...
        'NumColumns',nAmp, ...
        'Interpreter','tex');
    
    lgd_states.Box = 'on';
    lgd_states.FontName = 'Courier New';
    
    drawnow;
    lgd_states.Units = 'normalized';
    
    pos = lgd_states.Position;
    pos(1) = 0.5 - pos(3)/2;
    pos(2) = 0.035;
    lgd_states.Position = pos;
    
    sgtitle(sprintf('Linearized response to sinusoidal input | p_s = %d bar | %s | %s', ...
        ps_bar_task4, cyl_name, valve_name), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');
    
    file_states_4B = fullfile(figure_path, ...
        sprintf('fig_%d_task4B_sine_states_%s.pdf', fig_num_states, f_labels{jf}));
    
    exportgraphics(fig_states_4B, file_states_4B, 'ContentType','vector');
    
    Sim4B(jf).figure.states = file_states_4B;
    
    disp(' ');
    disp('Task 4B State Figure Saved');
    fprintf('%s\n', file_states_4B);
    
    
    % Plot 2 - flows for current frequency
    
    fig_flows_4B = figure('Color','w');
    tl_flows_4B = tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
    
    for i = 1:nAmp
    
        S = Sim4B(jf).AmplitudeCases(i);
    
        nexttile(i);
        hold on; box on;
    
        plot(S.t, S.q1*60000, '-', ...
            'Color', colors_amp(1,:), ...
            'LineWidth', 1.4, ...
            'HandleVisibility','off');
    
        plot(S.t, S.q2*60000, '--', ...
            'Color', colors_amp(2,:), ...
            'LineWidth', 1.4, ...
            'HandleVisibility','off');
    
        yline(S.Metrics.q_required*60000, 'k:', ...
            'LineWidth', 1.2, ...
            'HandleVisibility','off');
 
        yline(S.ValveFlow.Qv_input_Lmin, 'r-.', ...
            'LineWidth', 1.3, ...
            'HandleVisibility','off');

        yline(-S.ValveFlow.Qv_input_Lmin, 'r-.', ...
            'LineWidth', 1.3, ...
            'HandleVisibility','off');
    
        xlabel('Time [s]');
        ylabel('Flow [L/min]');
        title(sprintf('u = %.1f V (%d%%)', S.u_amp, S.u_percent), ...
            'Interpreter','tex');
        
        y_max_plot = S.ValveFlow.Qv_input_Lmin + 0.5;
        ylim([-y_max_plot y_max_plot]);
    end
    
    tl_flows_4B.Position(2) = 0.17;
    tl_flows_4B.Position(4) = 0.72;
    
    ax_leg_flows_4B = axes(fig_flows_4B, ...
        'Position',[0 0 1 1], ...
        'Visible','off');
    
    hold(ax_leg_flows_4B,'on');
    
    h_leg_flows = gobjects(4,1);
    
    h_leg_flows(1) = plot(ax_leg_flows_4B, NaN, NaN, '-', ...
        'Color', colors_amp(1,:), ...
        'LineWidth', 1.5);
    
    h_leg_flows(2) = plot(ax_leg_flows_4B, NaN, NaN, '--', ...
        'Color', colors_amp(2,:), ...
        'LineWidth', 1.5);
    
    h_leg_flows(3) = plot(ax_leg_flows_4B, NaN, NaN, 'k:', ...
        'LineWidth', 1.2);
    
    h_leg_flows(4) = plot(ax_leg_flows_4B, NaN, NaN, 'r-.', ...
        'LineWidth', 1.3);
    
    labels_flows = { ...
        'q_1 required', ...
        'q_2 required', ...
        'required max flow', ...
        'available valve flow'};
    
    lgd_flows = legend(ax_leg_flows_4B, h_leg_flows, labels_flows, ...
        'Orientation','horizontal', ...
        'Location','southoutside', ...
        'NumColumns',4, ...
        'Interpreter','tex');
    
    lgd_flows.Box = 'on';
    lgd_flows.FontName = 'Courier New';
    
    drawnow;
    lgd_flows.Units = 'normalized';
    
    pos = lgd_flows.Position;
    pos(1) = 0.5 - pos(3)/2;
    pos(2) = 0.035;
    lgd_flows.Position = pos;
    
    sgtitle(sprintf('Cylinder & valve flow | f = %.3f Hz | p_s = %d bar | %s | %s', ...
        f_Hz, ps_bar_task4, cyl_name, valve_name), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');
    
    file_flows_4B = fullfile(figure_path, ...
        sprintf('fig_%d_task4B_sine_flows_%s.pdf', fig_num_flows, f_labels{jf}));
    
    exportgraphics(fig_flows_4B, file_flows_4B, 'ContentType','vector');
    
    Sim4B(jf).figure.flows = file_flows_4B;
    
    disp(' ');
    disp('Task 4B Flow Figure Saved');
    fprintf('%s\n', file_flows_4B);

end

%  11.4 Summary table

Task4B_SummaryTable = table( ...
    Summary4B_freq_Hz, ...
    Summary4B_input_percent, ...
    Summary4B_input_V, ...
    Summary4B_Max_p1_bar, ...
    Summary4B_Max_p2_bar, ...
    Summary4B_Max_abs_Delta_xp_mm, ...
    Summary4B_Required_flow_L_min, ...
    Summary4B_Qv_100_L_min, ...
    Summary4B_Qv_input_L_min, ...
    Summary4B_Flow_margin_percent, ...
    Summary4B_Valve_sufficient, ...
    Summary4B_Max_abs_q1_L_min, ...
    Summary4B_Max_abs_q2_L_min, ...
    Summary4B_Min_p1_bar, ...
    Summary4B_Min_p2_bar, ...
    Summary4B_Max_xp_mm, ...
    Summary4B_Min_xp_mm, ...
    Summary4B_Max_abs_vp_mm_s, ...
    Summary4B_Max_abs_xv_um, ...
    Summary4B_Max_abs_vv_mm_s, ...
    'VariableNames', { ...
        'Frequency_Hz', ...
        'Input_percent', ...
        'Input_V', ...
        'Max_p1_bar', ...
        'Max_p2_bar', ...
        'Max_abs_Delta_xp_mm', ...
        'Required_flow_L_min', ...
        'Valve_flow_100_percent_L_min', ...
        'Valve_flow_input_L_min', ...
        'Flow_margin_percent', ...
        'Valve_sufficient', ...
        'Max_abs_q1_L_min', ...
        'Max_abs_q2_L_min', ...
        'Min_p1_bar', ...
        'Min_p2_bar', ...
        'Max_xp_mm', ...
        'Min_xp_mm', ...
        'Max_abs_vp_mm_s', ...
        'Max_abs_xv_um', ...
        'Max_abs_vv_mm_s' ...
    });

disp(' ');
disp('Task 4B Sinusoidal Response Summary');
disp(Task4B_SummaryTable);

writetable(Task4B_SummaryTable, fullfile(data_part2b_path, 'part2b_task4B_linearized_sinusoidal_response_summary.csv'));

%  11.5 Save Task 4B results

task4B_linearized_data = struct();

task4B_linearized_data.description = ...
    'Task 4B - Linearized response of hydraulic cylinder coupled to servo valve under sinusoidal inputs';

task4B_linearized_data.ps_bar = ps_bar_task4;
task4B_linearized_data.ps_Pa  = ps_task4;

task4B_linearized_data.cylinder = cyl_name;
task4B_linearized_data.valve    = valve_name;

task4B_linearized_data.A1 = A1;
task4B_linearized_data.A2 = A2;
task4B_linearized_data.L_task4 = L_task4;
task4B_linearized_data.V10 = V10;
task4B_linearized_data.V20 = V20;

task4B_linearized_data.P10 = P10;
task4B_linearized_data.P20 = P20;
task4B_linearized_data.xp0 = xp0;
task4B_linearized_data.vp0 = vp0;

task4B_linearized_data.xv0 = xv0;
task4B_linearized_data.vv0 = vv0;
task4B_linearized_data.xv0_coeff = xv0_coeff;

task4B_linearized_data.Kq1 = Kq1;
task4B_linearized_data.Kq2 = Kq2;
task4B_linearized_data.Kc1 = Kc1;
task4B_linearized_data.Kc2 = Kc2;

task4B_linearized_data.A_lin = A_lin;
task4B_linearized_data.B_lin = B_lin;
task4B_linearized_data.eigenvalues = lambda_lin;

task4B_linearized_data.u_vec = u_vec;
task4B_linearized_data.u_percent = u_perc;
task4B_linearized_data.u_max = u_max;

task4B_linearized_data.f_vec_Hz = f_vec_Hz;
task4B_linearized_data.f_labels = f_labels;
task4B_linearized_data.f90_omega_v_Hz = f90_omega_v_Hz;
task4B_linearized_data.tspan = tspan_sin;

task4B_linearized_data.valve_flow.QN_gpm = QN_valve_gpm;
task4B_linearized_data.valve_flow.dpN_psi = dpN_valve_psi;
task4B_linearized_data.valve_flow.dp_ref_Pa = dp_valve_ref_Pa;
task4B_linearized_data.valve_flow.dp_ref_psi = dp_valve_ref_psi;
task4B_linearized_data.valve_flow.Qv_100_gpm = Qv_100_gpm;
task4B_linearized_data.valve_flow.Qv_100_Lmin = Qv_100_Lmin;

task4B_linearized_data.par = par;
task4B_linearized_data.Sim4B = Sim4B;
task4B_linearized_data.SummaryTable = Task4B_SummaryTable;

file_task4B_mat = fullfile(data_part2b_path, ...
    'part2b_task4B_linearized_sinusoidal_response.mat');

save(file_task4B_mat, 'task4B_linearized_data');

disp(' ');
disp('Task 4B Linearized Data Saved');
fprintf('%s\n', file_task4B_mat);

%% 12. Save complete Part II(b) data

part2b_data = struct();

part2b_data.description = ...
    'Part II(b) complete results: hydraulic cylinder coupled to servovalve dynamics';

part2b_data.cylinder_data = cylinder_data;
part2b_data.valve_data = valve_data;
part2b_data.task2_geometric_eigenvalues = task2_data;
part2b_data.task2_stroke_sweep = task2_L_data;
part2b_data.task3_pressure_sweep = task3_data;
part2b_data.task4A_step_response = task4A_linearized_data;
part2b_data.task4B_sinusoidal_response = task4B_linearized_data;

part2b_data.paths.data_part2b_path = data_part2b_path;
part2b_data.paths.figure_path = figure_path;

part2b_file = fullfile(data_part2b_path, 'part2b_complete_results.mat');
save(part2b_file, 'part2b_data');

disp(' ');
disp('Part II(b) complete data saved');
fprintf('%s\n', part2b_file);

%% 13. Local function

function dXdt = servo_hydraulic_linearized_ode(~, X, u, A_lin, B_lin)

dXdt = A_lin*X + B_lin*u;

end 
