%% REPORT 2 - PART II(a)
% Nonlinear and Linearized Dynamics of a Servo-Hydraulic Cylinder
%
% Author: Giulio La Sala
%
% This script supports Part II(a) of Report 2 for the course Fluid Power
% and Motion Control. It analyzes a symmetric hydraulic cylinder actuated
% by an ideal zero-lapped servo valve without including the servovalve
% spool dynamics.
%
% The script performs the following tasks:
%
%   1) Computes static operating points for different supply pressures and
%      valve openings using the nonlinear cylinder model.
%   2) Simulates nonlinear transient responses around the operating points.
%   3) Builds and analyzes the corresponding linearized models.
%   4) Compares nonlinear and linear perturbation responses for a closed
%      valve case.
%   5) Studies the valve coefficient behavior as a function of spool
%      position.
%
% State vector:
%
%     x = [p1; p2; xp; vp]
%
% where:
%
%     p1 = pressure in chamber 1 [Pa]
%     p2 = pressure in chamber 2 [Pa]
%     xp = piston displacement [m]
%     vp = piston velocity [m/s]

clear; clc; close all;

%% 1. Project paths and graphic defaults

script_path = fileparts(mfilename('fullpath'));
root_path   = fileparts(script_path);

figure_path = fullfile(root_path, 'FIGURES', 'PART 2A');
data_path   = fullfile(root_path, 'DATAS',   'PART 2A');

if ~exist(figure_path, 'dir')
    mkdir(figure_path);
end

if ~exist(data_path, 'dir')
    mkdir(data_path);
end

set(groot, 'DefaultTextInterpreter', 'none');
set(groot, 'DefaultLegendInterpreter', 'none');

set(groot, 'DefaultAxesFontName',   'Courier New');
set(groot, 'DefaultTextFontName',   'Courier New');
set(groot, 'DefaultLegendFontName', 'Courier New');

set(groot, 'DefaultAxesFontWeight', 'bold');
set(groot, 'DefaultTextFontWeight', 'bold');

%% 2. Physical parameters

par = struct();

par.A1     = 1.0e-3;       % chamber 1 piston area [m^2]
par.A2     = 1.0e-3;       % chamber 2 piston area [m^2]
par.beta   = 1.0e9;        % effective bulk modulus [Pa]
par.m      = 1000;         % moving mass [kg]
par.Stroke = 0.8;          % cylinder stroke [m]

par.V01 = par.A1*par.Stroke/2;     % chamber 1 volume at mid-stroke [m^3]
par.V02 = par.A2*par.Stroke/2;     % chamber 2 volume at mid-stroke [m^3]

par.Cq  = 0.67;            % valve discharge coefficient [-]
par.w   = 0.003962;        % valve area gradient [m]
par.Kf  = 500000;          % load stiffness [N/m]
par.Df  = 10000;           % viscous damping [N/(m/s)]
par.rho = 857;             % oil density [kg/m^3]
par.g   = 9.81;            % gravitational acceleration [m/s^2]

xv_max = 370e-6;           % maximum valve spool displacement [m]

%% 3. Simulation input sets

ps_vec_bar = [120 180 210];        % supply pressures [bar]
ps_vec     = ps_vec_bar*1e5;       % supply pressures [Pa]

xv_frac = [0.10 0.25 0.40];        % spool openings as fraction of xv_max [-]
vp0_vec_transient = [1e-3 5e-3 10e-3];  % initial velocity perturbations [m/s]

nP  = numel(ps_vec);
nXv = numel(xv_frac);
nVp = numel(vp0_vec_transient);

%% 4. Plot color definitions

rowColors = zeros(nXv,nP,3);

rowColors(1,:,:) = [
    0.0000 0.4470 0.7410
    0.3010 0.7450 0.9330
    0.4940 0.1840 0.5560
];

rowColors(2,:,:) = [
    0.8500 0.3250 0.0980
    0.9290 0.6940 0.1250
    0.6350 0.0780 0.1840
];

rowColors(3,:,:) = [
    0.4660 0.6740 0.1880
    0.0000 0.5000 0.0000
    0.2500 0.2500 0.2500
];

transientColors = rowColors;
transientColors(:,3,:) = [
    0.4940 0.1840 0.5560
    0.9290 0.3000 0.7500
    0.6000 0.4000 0.2000
];

%% 5. Task 1 solver settings

% The first task searches for the static operating point reached by the
% nonlinear cylinder model for each supply pressure and valve opening.

tspan_op = [0 5];

opts_op = odeset( ...
    'RelTol', 1e-9, ...
    'AbsTol', 1e-10, ...
    'MaxStep', 1e-3);

Responses = cell(nXv,nP);
OpData    = NaN(nXv,nP,4);
Residuals = NaN(nXv,nP,4);
t_steady  = NaN(nXv,nP);

%% 6. Task 1 nonlinear operating-point simulations

for ix = 1:nXv
    for ip = 1:nP

        ps  = ps_vec(ip);
        xv0 = xv_frac(ix)*xv_max;

        % Initial pressure estimate close to mechanical force balance.
        p10 = (ps + par.m*par.g/par.A1)/2;
        p20 = (ps - par.m*par.g/par.A2)/2;
        xp0 = 0;
        vp0 = 0;

        x0 = [p10; p20; xp0; vp0];

        ode_fun = @(t,x) cylinder_nl_task1(t,x,ps,xv0,par);
        [t,x] = ode15s(ode_fun,tspan_op,x0,opts_op);

        Responses{ix,ip}.t = t;
        Responses{ix,ip}.x = x;
        Responses{ix,ip}.ps_bar = ps_vec_bar(ip);
        Responses{ix,ip}.xv_percent = xv_frac(ix)*100;
        Responses{ix,ip}.xv_m = xv0;

        % Derivatives are evaluated along the trajectory to detect the
        % first time instant where velocity and acceleration are small.
        dx_all = zeros(size(x));

        for kk = 1:numel(t)
            dx_all(kk,:) = cylinder_nl_task1(t(kk),x(kk,:).',ps,xv0,par).';
        end

        vp_abs    = abs(x(:,4));
        dvpdt_abs = abs(dx_all(:,4));

        tol_v = 1e-6;      % velocity tolerance [m/s]
        tol_a = 1e-4;      % acceleration tolerance [m/s^2]
        t_min_check = 0.2; % minimum time before steady-state detection [s]

        idx_steady = find( ...
            t > t_min_check & ...
            vp_abs < tol_v & ...
            dvpdt_abs < tol_a, ...
            1, 'first');

        if ~isempty(idx_steady)
            t_steady(ix,ip) = t(idx_steady);
        end

        % For positive spool openings, the ideal zero-lapped valve drives
        % the final ideal operating point toward p1 = ps, p2 = 0, vp = 0.
        xop_raw = x(end,:).';

        if xop_raw(2) < 1e3
            p1op = ps;
            p2op = 0;
            xpop = (par.A1*p1op - par.A2*p2op - par.m*par.g)/par.Kf;
            vpop = 0;
        else
            p1op = xop_raw(1);
            p2op = xop_raw(2);
            xpop = xop_raw(3);
            vpop = xop_raw(4);
        end

        OpData(ix,ip,:) = [p1op, p2op, xpop, vpop];

        dxop = cylinder_nl_task1(0,[p1op; p2op; xpop; vpop],ps,xv0,par);
        Residuals(ix,ip,:) = dxop.';

    end
end

%% 7. Task 1 operating-point table

Task1Summary = [];

for ix = 1:nXv
    for ip = 1:nP

        xop = squeeze(OpData(ix,ip,:));
        res = squeeze(Residuals(ix,ip,:));

        Task1Summary = [Task1Summary; ...
            xv_frac(ix)*100, ...
            ps_vec_bar(ip), ...
            xv_frac(ix)*xv_max*1e6, ...
            xop(1)/1e5, ...
            xop(2)/1e5, ...
            xop(3)*1e3, ...
            xop(4)*1e3, ...
            res(1)/1e5, ...
            res(2)/1e5, ...
            res(3)*1e3, ...
            res(4), ...
            t_steady(ix,ip)];

    end
end

OpTable = array2table(Task1Summary, ...
    'VariableNames', { ...
    'xv_percent','ps_bar','xv_um', ...
    'p1op_bar','p2op_bar','xpop_mm','vpop_mm_s', ...
    'dp1dt_bar_s','dp2dt_bar_s','dxpdt_mm_s','dvpdt_m_s2', ...
    't_steady_s'});

disp(' ');
disp('Task 1 - Operating points');
disp(OpTable);

writetable(OpTable, fullfile(data_path, 'part2a_task1_operating_points.csv'));

%% 8. Task 1 operating-point plot

fig = figure('Color','w');
tl = tiledlayout(3,3,'TileSpacing','compact','Padding','compact');

tl.Position(2) = 0.15;
tl.Position(4) = 0.80;

for ix = 1:nXv

    nexttile;
    hold on; box on;

    for ip = 1:nP

        t = Responses{ix,ip}.t;
        x = Responses{ix,ip}.x;
        c = squeeze(rowColors(ix,ip,:)).';

        plot(t, x(:,1)/1e5, ...
            '-', ...
            'Color', c, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('p_1, %d bar', ps_vec_bar(ip)));

        plot(t, x(:,2)/1e5, ...
            '--', ...
            'Color', c, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('p_2, %d bar', ps_vec_bar(ip)));

    end

    yline(0,'k:','HandleVisibility','off');
    ylabel(sprintf('x_v = %.1f%%\nPressure [bar]',xv_frac(ix)*100), ...
        'Interpreter', 'tex');

    if ix == 1
        title('Chamber pressures');
    end

    if ix == nXv
        xlabel('Time [s]');
    end

    nexttile;
    hold on; box on;

    for ip = 1:nP

        t = Responses{ix,ip}.t;
        x = Responses{ix,ip}.x;
        c = squeeze(rowColors(ix,ip,:)).';

        plot(t, x(:,3)*1e3, ...
            '-', ...
            'Color', c, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('%d bar', ps_vec_bar(ip)));

    end

    ylabel('x_p [mm]', 'Interpreter', 'tex');

    if ix == 1
        title('Piston position');
    end

    if ix == nXv
        xlabel('Time [s]');
    end

    nexttile;
    hold on; box on;

    for ip = 1:nP

        t = Responses{ix,ip}.t;
        x = Responses{ix,ip}.x;
        c = squeeze(rowColors(ix,ip,:)).';

        plot(t, x(:,4)*1e3, ...
            '-', ...
            'Color', c, ...
            'LineWidth', 1.5, ...
            'DisplayName', sprintf('%d bar', ps_vec_bar(ip)));

    end

    yline(0,'k:','HandleVisibility','off');
    ylabel('v_p [mm/s]', 'Interpreter', 'tex');

    if ix == 1
        title('Piston velocity');
    end

    if ix == nXv
        xlabel('Time [s]');
    end

end

ax_leg = axes(fig,'Position',[0 0 1 1],'Visible','off');
hold(ax_leg,'on');

h = [];
labels = {};

for ip = 1:nP
    for ix = 1:nXv

        c = squeeze(rowColors(ix,ip,:)).';

        h(end+1) = plot(ax_leg,NaN,NaN,'-', ...
            'Color',c, ...
            'LineWidth',2.0);

        labels{end+1} = sprintf('x_v = %.1f%%, p_s = %d bar', ...
            xv_frac(ix)*100, ps_vec_bar(ip));

    end
end

lgd = legend(ax_leg, h, labels, ...
    'Orientation','horizontal', ...
    'NumColumns',3, ...
    'Interpreter','tex');

lgd.Box = 'on';
lgd.FontName = 'Courier New';
lgd.Position = [0.25 0.02 0.50 0.05];

exportgraphics(fig, ...
    fullfile(figure_path, 'fig_1_part2a_operating_points.pdf'), ...
    'ContentType', 'vector');

%% 9. Save Task 1 data

task1_data = struct();
task1_data.par = par;
task1_data.xv_max = xv_max;
task1_data.ps_vec_bar = ps_vec_bar;
task1_data.ps_vec = ps_vec;
task1_data.xv_frac = xv_frac;
task1_data.Responses = Responses;
task1_data.OpData = OpData;
task1_data.Residuals = Residuals;
task1_data.t_steady = t_steady;
task1_data.OpTable = OpTable;

save(fullfile(data_path, 'part2a_task1_operating_points.mat'), 'task1_data');

%% 10. Task 2(a) nonlinear transient response settings

% The nonlinear transient response is simulated by perturbing the piston
% velocity around each operating point while keeping pressure and position
% initially equal to the computed static values.

tspan_tr = [0 1.0];

opts_tr = odeset( ...
    'RelTol', 1e-9, ...
    'AbsTol', 1e-10, ...
    'MaxStep', 1e-3);

TransientResponses = cell(nXv,nP,nVp);

%% 11. Task 2(a) nonlinear transient simulations

for ix = 1:nXv
    for ip = 1:nP

        ps  = ps_vec(ip);
        xv0 = xv_frac(ix)*xv_max;
        xop_tr = squeeze(OpData(ix,ip,:));

        for iv = 1:nVp

            x0_tr = xop_tr;
            x0_tr(4) = xop_tr(4) + vp0_vec_transient(iv);

            ode_fun = @(t,x) cylinder_nl_transient(t,x,ps,xv0,par);
            [t_tr,x_tr] = ode15s(ode_fun,tspan_tr,x0_tr,opts_tr);

            % Diagnostic signed chamber-2 flow used to verify the pressure
            % and flow behavior close to tank pressure.
            p2  = x_tr(:,2);
            qL2 = par.Cq*par.w*xv0 .* sign(p2) .* sqrt((2/par.rho)*abs(p2));

            TransientResponses{ix,ip,iv}.t = t_tr;
            TransientResponses{ix,ip,iv}.x = x_tr;
            TransientResponses{ix,ip,iv}.xop_tr = xop_tr;
            TransientResponses{ix,ip,iv}.qL2 = qL2;
            TransientResponses{ix,ip,iv}.ps_bar = ps_vec_bar(ip);
            TransientResponses{ix,ip,iv}.xv_percent = xv_frac(ix)*100;
            TransientResponses{ix,ip,iv}.vp0_m_s = vp0_vec_transient(iv);

        end
    end
end

%% 12. Task 2(a) nonlinear transient table

Task2aSummary = [];

for ix = 1:nXv
    for ip = 1:nP
        for iv = 1:nVp

            x_tr = TransientResponses{ix,ip,iv}.x;
            qL2  = TransientResponses{ix,ip,iv}.qL2;

            Task2aSummary = [Task2aSummary; ...
                xv_frac(ix)*100, ...
                ps_vec_bar(ip), ...
                vp0_vec_transient(iv)*1e3, ...
                max(x_tr(:,1))/1e5, ...
                min(x_tr(:,1))/1e5, ...
                max(x_tr(:,2))/1e5, ...
                min(x_tr(:,2))/1e5, ...
                max(x_tr(:,3))*1e3, ...
                min(x_tr(:,3))*1e3, ...
                max(abs(x_tr(:,4)))*1e3, ...
                max(abs(qL2))*60000, ...
                x_tr(end,1)/1e5, ...
                x_tr(end,2)/1e5, ...
                x_tr(end,3)*1e3, ...
                x_tr(end,4)*1e3];

        end
    end
end

TransientTable = array2table(Task2aSummary, ...
    'VariableNames',{ ...
    'xv_percent','ps_bar','vp0_mm_s', ...
    'p1max_bar','p1min_bar', ...
    'p2max_bar','p2min_bar', ...
    'xpmax_mm','xpmin_mm', ...
    'vpmax_abs_mm_s', ...
    'qL2max_abs_L_min', ...
    'p1final_bar','p2final_bar','xpfinal_mm','vpfinal_mm_s'});

disp(' ');
disp('Task 2(a) - Nonlinear transient response');
disp(TransientTable);

writetable(TransientTable, fullfile(data_path, 'part2a_task2a_nonlinear_transient.csv'));

%% 13. Task 2(a) nonlinear transient state plots

for ix = 1:nXv

    fig = figure('Color','w');
    tl = tiledlayout(4,nP,'TileSpacing','compact','Padding','compact');

    for r = 1:4
        for ip = 1:nP

            nexttile;
            hold on; box on;

            for iv = 1:nVp

                t = TransientResponses{ix,ip,iv}.t;
                x = TransientResponses{ix,ip,iv}.x;
                xop_plot = TransientResponses{ix,ip,iv}.xop_tr;

                c = squeeze(transientColors(iv,ip,:)).';

                switch r
                    case 1
                        y = x(:,1)/1e5;
                        y_op = xop_plot(1)/1e5;
                        ylab = 'p_1 [bar]';
                        ttl = sprintf('p_s = %d bar', ps_vec_bar(ip));
                        ylim([ps_vec_bar(ip)-3, ps_vec_bar(ip)+1.5]);

                    case 2
                        y = x(:,2)/1e5;
                        y_op = xop_plot(2)/1e5;
                        ylab = 'p_2 [bar]';
                        ttl = '';
                        ylim([-1.5, 3]);

                    case 3
                        y = x(:,3)*1e3;
                        y_op = xop_plot(3)*1e3;
                        ylab = 'x_p [mm]';
                        ttl = '';

                    case 4
                        y = x(:,4)*1e3;
                        y_op = 0;
                        ylab = 'v_p [mm/s]';
                        ttl = '';
                end

                plot(t, y, ...
                    'Color',c, ...
                    'LineWidth',1.4, ...
                    'DisplayName',sprintf('v_{p0}=%.1f mm/s', ...
                    vp0_vec_transient(iv)*1e3));

            end

            yline(y_op,'k:','LineWidth',1.0,'HandleVisibility','off');

            if r == 2
                yline(0,'k:','LineWidth',1.0,'HandleVisibility','off');
            end

            if r == 1
                title(ttl, 'Interpreter','tex');
            end

            if ip == 1
                ylabel(ylab,'Interpreter','tex');
            end

            if r == 4
                xlabel('Time [s]');
            end

        end
    end

    sgtitle(sprintf('Nonlinear transient response, x_v = %.1f%%', ...
        xv_frac(ix)*100), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');

    tl.Position(2) = 0.15;
    tl.Position(4) = 0.75;

    ax_leg = axes(fig,'Position',[0 0 1 1],'Visible','off');
    hold(ax_leg,'on');

    labels = {};
    h = [];

    for iv = 1:nVp
        for ip = 1:nP

            c = squeeze(transientColors(iv,ip,:)).';

            h(end+1) = plot(ax_leg,NaN,NaN,'-', ...
                'Color',c, ...
                'LineWidth',2);

            labels{end+1} = sprintf('v_{p0} = %.1f mm/s, p_s = %d bar', ...
                vp0_vec_transient(iv)*1e3, ps_vec_bar(ip));

        end
    end

    lgd = legend(ax_leg,h,labels, ...
        'Orientation','horizontal', ...
        'NumColumns',3, ...
        'Interpreter','tex');

    lgd.Box = 'on';
    lgd.FontName = 'Courier New';

    drawnow;
    lgd.Units = 'normalized';
    lgd.Position = [0.25 0.025 0.50 0.05];

    exportgraphics(fig, ...
        fullfile(figure_path, sprintf( ...
        'fig_%d_part2a_nonlinear_transient_xv_%02.0f_percent.pdf', ...
        ix+1, xv_frac(ix)*100)), ...
        'ContentType', 'vector');

end

%% 14. Task 2(a) chamber-2 pressure and flow diagnostic plots

for ix = 1:nXv

    fig = figure('Color','w');
    tl = tiledlayout(nP,2,'TileSpacing','compact','Padding','compact');

    for ip = 1:nP

        nexttile;
        hold on; box on;

        for iv = 1:nVp

            t = TransientResponses{ix,ip,iv}.t;
            x = TransientResponses{ix,ip,iv}.x;
            c = squeeze(transientColors(iv,ip,:)).';

            plot(t, x(:,2)/1e5, ...
                '-', ...
                'Color',c, ...
                'LineWidth',1.4, ...
                'DisplayName',sprintf('v_{p0}=%.1f mm/s', ...
                vp0_vec_transient(iv)*1e3));

            xlim([0 0.5]);

        end

        yline(0,'k:','LineWidth',1.0,'HandleVisibility','off');
        ylabel(sprintf('p_s = %d bar\np_2 [bar]',ps_vec_bar(ip)), ...
            'Interpreter','tex');

        if ip == nP
            xlabel('Time [s]');
        end

        nexttile;
        hold on; box on;

        for iv = 1:nVp

            t   = TransientResponses{ix,ip,iv}.t;
            qL2 = TransientResponses{ix,ip,iv}.qL2;
            c = squeeze(transientColors(iv,ip,:)).';

            plot(t, qL2*60000, ...
                '-', ...
                'Color',c, ...
                'LineWidth',1.4, ...
                'DisplayName',sprintf('v_{p0}=%.1f mm/s', ...
                vp0_vec_transient(iv)*1e3));

            xlim([0 0.5]);

        end

        yline(0,'k:','LineWidth',1.0,'HandleVisibility','off');
        ylabel('q_{L2} [L/min]', 'Interpreter','tex');

        if ip == nP
            xlabel('Time [s]');
        end

    end

    sgtitle(sprintf('Chamber 2 pressure and flow, x_v = %.1f%%', ...
        xv_frac(ix)*100), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');

    tl.Position(2) = 0.15;
    tl.Position(4) = 0.75;

    ax_leg = axes(fig,'Position',[0 0 1 1],'Visible','off');
    hold(ax_leg,'on');

    labels = {};
    h = [];

    for iv = 1:nVp
        for ip = 1:nP

            c = squeeze(transientColors(iv,ip,:)).';

            h(end+1) = plot(ax_leg,NaN,NaN,'-', ...
                'Color',c, ...
                'LineWidth',2);

            labels{end+1} = sprintf('v_{p0} = %.1f mm/s, p_s = %d bar', ...
                vp0_vec_transient(iv)*1e3, ps_vec_bar(ip));

        end
    end

    lgd = legend(ax_leg,h,labels, ...
        'Orientation','horizontal', ...
        'NumColumns',3, ...
        'Interpreter','tex');

    lgd.Box = 'on';
    lgd.FontName = 'Courier New';

    drawnow;
    lgd.Units = 'normalized';
    lgd.Position = [0.22 0.025 0.56 0.06];

    exportgraphics(fig, ...
        fullfile(figure_path, sprintf( ...
        'fig_%d_part2a_diagnostic_p2_q2_xv_%02.0f_percent.pdf', ...
        ix+4, xv_frac(ix)*100)), ...
        'ContentType', 'vector');

end

%% 15. Save Task 2(a) data

task2a_data = struct();
task2a_data.par = par;
task2a_data.xv_max = xv_max;
task2a_data.ps_vec_bar = ps_vec_bar;
task2a_data.ps_vec = ps_vec;
task2a_data.xv_frac = xv_frac;
task2a_data.vp0_vec_transient = vp0_vec_transient;
task2a_data.OpData = OpData;
task2a_data.TransientResponses = TransientResponses;
task2a_data.TransientTable = TransientTable;

save(fullfile(data_path, 'part2a_task2a_nonlinear_transient.mat'), 'task2a_data');

%% 16. Task 2(b) linearized model settings

% The linearized model is assembled around the operating points computed in
% Task 1. Valve coefficients are evaluated at a finite balanced pressure
% drop to avoid the singular derivative at the ideal point p2 = 0.

LinearResponses = cell(nXv,nP,nVp);
A_lin_cell      = cell(nXv,nP);
EigLin          = cell(nXv,nP);

CoeffSummary = [];
EigSummary   = [];

Kc0 = 0*(1.0e-3/60)/(10.0e5);     % leakage coefficient [m^3/(s Pa)]

opts_lin = odeset( ...
    'RelTol', 1e-9, ...
    'AbsTol', 1e-10, ...
    'MaxStep', 1e-3);

disp(' ');
disp('Task 2(b) - Linearized model around operating points');
disp('Valve coefficients are evaluated at a finite balanced pressure-drop reference state.');

%% 17. Task 2(b) linearized model construction and simulation

for ix = 1:nXv
    for ip = 1:nP

        ps  = ps_vec(ip);
        xv0 = xv_frac(ix)*xv_max;

        p1op = OpData(ix,ip,1);
        p2op = OpData(ix,ip,2);
        xpop = OpData(ix,ip,3);

        V1op = par.V01 + par.A1*xpop;
        V2op = par.V02 - par.A2*xpop;

        P10_ref = (ps + par.m*par.g/par.A1)/2;
        P20_ref = (ps - par.m*par.g/par.A2)/2;

        dp1_ref = ps - P10_ref;
        dp2_ref = P20_ref;

        Kc1 = par.Cq*par.w*xv0/(2*sqrt(par.rho*dp1_ref));
        Kq1 = par.Cq*par.w*sqrt((2/par.rho)*dp1_ref);

        Kc2 = par.Cq*par.w*xv0/(2*sqrt(par.rho*dp2_ref));
        Kq2 = par.Cq*par.w*sqrt((2/par.rho)*dp2_ref);

        A_lin = [ ...
            -par.beta*(Kc1 + Kc0)/V1op,   par.beta*Kc0/V1op,          0,   -par.beta*par.A1/V1op;
            -par.beta*Kc0/V2op,          -par.beta*(Kc2 - Kc0)/V2op,  0,    par.beta*par.A2/V2op;
             0,                           0,                          0,    1;
             par.A1/par.m,               -par.A2/par.m,              -par.Kf/par.m, -par.Df/par.m];

        eig_i = eig(A_lin);

        A_lin_cell{ix,ip} = A_lin;
        EigLin{ix,ip} = eig_i;

        CoeffSummary = [CoeffSummary; ...
            xv_frac(ix)*100, ps_vec_bar(ip), xv0*1e6, ...
            p1op/1e5, p2op/1e5, xpop*1e3, ...
            dp1_ref/1e5, dp2_ref/1e5, ...
            V1op, V2op, ...
            Kq1, Kq2, Kc1, Kc2];

        EigSummary = [EigSummary; ...
            xv_frac(ix)*100, ps_vec_bar(ip), ...
            real(eig_i(1)), imag(eig_i(1)), ...
            real(eig_i(2)), imag(eig_i(2)), ...
            real(eig_i(3)), imag(eig_i(3)), ...
            real(eig_i(4)), imag(eig_i(4))];

        for iv = 1:nVp

            tspan_l = [0 2];
            dx0 = [0; 0; 0; vp0_vec_transient(iv)];

            ode_lin = @(t,dx) A_lin*dx;
            [t_lin,dx_lin] = ode15s(ode_lin,tspan_l,dx0,opts_lin);

            LinearResponses{ix,ip,iv}.t  = t_lin;
            LinearResponses{ix,ip,iv}.dx = dx_lin;
            LinearResponses{ix,ip,iv}.A_lin = A_lin;
            LinearResponses{ix,ip,iv}.eig = eig_i;
            LinearResponses{ix,ip,iv}.ps_bar = ps_vec_bar(ip);
            LinearResponses{ix,ip,iv}.xv_percent = xv_frac(ix)*100;
            LinearResponses{ix,ip,iv}.vp0_m_s = vp0_vec_transient(iv);

        end

    end
end

%% 18. Task 2(b) coefficient and eigenvalue tables

CoeffTable = array2table(CoeffSummary, ...
    'VariableNames',{ ...
    'xv_percent','ps_bar','xv_um', ...
    'p1op_bar','p2op_bar','xpop_mm', ...
    'dp1ref_bar','dp2ref_bar', ...
    'V1op_m3','V2op_m3', ...
    'Kq1','Kq2','Kc1','Kc2'});

EigTable = array2table(EigSummary, ...
    'VariableNames',{ ...
    'xv_percent','ps_bar', ...
    'lambda1_real','lambda1_imag', ...
    'lambda2_real','lambda2_imag', ...
    'lambda3_real','lambda3_imag', ...
    'lambda4_real','lambda4_imag'});

disp(' ');
disp('Task 2(b) - Linear coefficient table');
disp(CoeffTable);

disp(' ');
disp('Task 2(b) - Linear eigenvalue table');
disp(EigTable);

writetable(CoeffTable, fullfile(data_path, 'part2a_task2b_linear_coefficients.csv'));
writetable(EigTable,   fullfile(data_path, 'part2a_task2b_linear_eigenvalues.csv'));

%% 19. Task 2(b) linearized transient plots

for ix = 1:nXv

    fig = figure('Color','w');
    tl = tiledlayout(4,nP,'TileSpacing','compact','Padding','compact');

    for r = 1:4
        for ip = 1:nP

            nexttile;
            hold on; box on;

            y_all = [];

            for iv = 1:nVp

                t  = LinearResponses{ix,ip,iv}.t;
                dx = LinearResponses{ix,ip,iv}.dx;
                c = squeeze(transientColors(iv,ip,:)).';

                switch r
                    case 1
                        y = dx(:,1)/1e5;
                        ylab = '\Delta p_1 [bar]';
                        ttl = sprintf('p_s = %d bar', ps_vec_bar(ip));

                    case 2
                        y = dx(:,2)/1e5;
                        ylab = '\Delta p_2 [bar]';
                        ttl = '';

                    case 3
                        y = dx(:,3)*1e3;
                        ylab = '\Delta x_p [mm]';
                        ttl = '';

                    case 4
                        y = dx(:,4)*1e3;
                        ylab = '\Delta v_p [mm/s]';
                        ttl = '';
                end

                y_all = [y_all; y];

                plot(t, y, ...
                    'Color',c, ...
                    'LineWidth',1.4, ...
                    'DisplayName',sprintf('v_{p0}=%.1f mm/s', ...
                    vp0_vec_transient(iv)*1e3));

            end

            yline(0,'k:','LineWidth',1.0,'HandleVisibility','off');

            if r == 1
                title(ttl,'Interpreter','tex');
            end

            if ip == 1
                ylabel(ylab,'Interpreter','tex');
            end

            if r == 4
                xlabel('Time [s]');
            end

            xlim([0 2]);

            ymin = min(y_all);
            ymax = max(y_all);
            dy = ymax - ymin;

            if dy < 1e-12
                ylim([-1 1]);
            else
                ylim([ymin - 0.10*dy, ymax + 0.10*dy]);
            end

        end
    end

    sgtitle(sprintf('Linearized transient response, x_v = %.1f%%', ...
        xv_frac(ix)*100), ...
        'Interpreter','tex', ...
        'FontName','Courier New', ...
        'FontWeight','bold');

    tl.Position(2) = 0.15;
    tl.Position(4) = 0.75;

    ax_leg = axes(fig,'Position',[0 0 1 1],'Visible','off');
    hold(ax_leg,'on');

    labels = {};
    h = [];

    for iv = 1:nVp
        for ip = 1:nP

            c = squeeze(transientColors(iv,ip,:)).';

            h(end+1) = plot(ax_leg,NaN,NaN,'-', ...
                'Color',c, ...
                'LineWidth',2);

            labels{end+1} = sprintf('v_{p0} = %.1f mm/s, p_s = %d bar', ...
                vp0_vec_transient(iv)*1e3, ps_vec_bar(ip));

        end
    end

    lgd = legend(ax_leg,h,labels, ...
        'Orientation','horizontal', ...
        'NumColumns',3, ...
        'Interpreter','tex');

    lgd.Box = 'on';
    lgd.FontName = 'Courier New';

    drawnow;
    lgd.Units = 'normalized';
    lgd.Position = [0.22 0.025 0.56 0.06];

    exportgraphics(fig, ...
        fullfile(figure_path, sprintf( ...
        'fig_%d_part2a_linear_transient_xv_%02.0f_percent.pdf', ...
        ix+7, xv_frac(ix)*100)), ...
        'ContentType', 'vector');

end

%% 20. Save Task 2(b) data

task2b_data = struct();
task2b_data.par = par;
task2b_data.xv_max = xv_max;
task2b_data.ps_vec_bar = ps_vec_bar;
task2b_data.ps_vec = ps_vec;
task2b_data.xv_frac = xv_frac;
task2b_data.vp0_vec_transient = vp0_vec_transient;
task2b_data.A_lin_cell = A_lin_cell;
task2b_data.EigLin = EigLin;
task2b_data.LinearResponses = LinearResponses;
task2b_data.CoeffTable = CoeffTable;
task2b_data.EigTable = EigTable;

save(fullfile(data_path, 'part2a_task2b_linearized_model.mat'), 'task2b_data');

%% 21. Task 2(c) nonlinear versus linear

% The comparison is performed at p_s = 180 bar and x_v = 0. The
% nonlinear and linear responses are compared in perturbation coordinates.

ps_ref_bar = 180;
ps_ref     = ps_ref_bar*1e5;

xv0_compare = 0;

xop_cmp = [ ...
    ps_ref; ...
    0; ...
    (par.A1*ps_ref - par.m*par.g)/par.Kf; ...
    0];

tspan_cmp = [0 1.0];

opts_cmp = odeset( ...
    'RelTol', 1e-9, ...
    'AbsTol', 1e-10, ...
    'MaxStep', 1e-3);

P10 = (ps_ref + par.m*par.g/par.A1)/2;
P20 = (ps_ref - par.m*par.g/par.A2)/2;

dp1_ref = ps_ref - P10;
dp2_ref = P20;

Kc1 = par.Cq*par.w*xv0_compare/(2*sqrt(par.rho*dp1_ref));
Kq1 = par.Cq*par.w*sqrt((2/par.rho)*dp1_ref);

Kc2 = par.Cq*par.w*xv0_compare/(2*sqrt(par.rho*dp2_ref));
Kq2 = par.Cq*par.w*sqrt((2/par.rho)*dp2_ref);

V1op = par.V01 + par.A1*xop_cmp(3);
V2op = par.V02 - par.A2*xop_cmp(3);

A_cmp = [ ...
    -par.beta*(Kc1 + Kc0)/V1op,   par.beta*Kc0/V1op,          0,   -par.beta*par.A1/V1op;
    -par.beta*Kc0/V2op,          -par.beta*(Kc2 - Kc0)/V2op,  0,    par.beta*par.A2/V2op;
     0,                           0,                          0,    1;
     par.A1/par.m,               -par.A2/par.m,              -par.Kf/par.m, -par.Df/par.m];

eig_cmp = eig(A_cmp);

%% 22. Task 2(c) nonlinear versus linear simulations

CompareResponses = cell(nVp,1);
SummaryCmp = [];

for iv = 1:nVp

    vp0 = vp0_vec_transient(iv);

    x0_NL = xop_cmp;
    x0_NL(4) = vp0;

    ode_NL = @(t,x) cylinder_nl_transient(t,x,ps_ref,xv0_compare,par);
    [t_NL,x_NL] = ode15s(ode_NL,tspan_cmp,x0_NL,opts_cmp);

    dx_NL = x_NL - xop_cmp.';

    dx0_L = [0; 0; 0; vp0];
    ode_L = @(t,dx) A_cmp*dx;
    [t_L,dx_L] = ode15s(ode_L,tspan_cmp,dx0_L,opts_cmp);

    dx_L_on_NL = interp1(t_L,dx_L,t_NL,'linear','extrap');
    err = dx_NL - dx_L_on_NL;

    rms_err = sqrt(mean(err.^2,1));
    max_err = max(abs(err),[],1);

    CompareResponses{iv}.t_NL = t_NL;
    CompareResponses{iv}.x_NL = x_NL;
    CompareResponses{iv}.dx_NL = dx_NL;
    CompareResponses{iv}.t_L = t_L;
    CompareResponses{iv}.dx_L = dx_L;
    CompareResponses{iv}.rms_err = rms_err;
    CompareResponses{iv}.max_err = max_err;
    CompareResponses{iv}.vp0_m_s = vp0;

    SummaryCmp = [SummaryCmp; ...
        ps_ref_bar, ...
        vp0*1e3, ...
        rms_err(1)/1e5, rms_err(2)/1e5, rms_err(3)*1e3, rms_err(4)*1e3, ...
        max_err(1)/1e5, max_err(2)/1e5, max_err(3)*1e3, max_err(4)*1e3];

end

CompareTable = array2table(SummaryCmp, ...
    'VariableNames',{ ...
    'ps_bar','vp0_mm_s', ...
    'rms_dp1_bar','rms_dp2_bar','rms_dxp_mm','rms_dvp_mm_s', ...
    'max_dp1_bar','max_dp2_bar','max_dxp_mm','max_dvp_mm_s'});

disp(' ');
disp('Task 2(c) - Nonlinear versus linear error table');
disp(CompareTable);

writetable(CompareTable, fullfile(data_path, 'part2a_task2c_nonlinear_vs_linear_errors.csv'));

%% 23. Task 2(c) nonlinear versus linear comparison plot

colors_NL = [
    0.0000 0.4470 0.7410
    0.8500 0.3250 0.0980
    0.4660 0.6740 0.1880
];

colors_L = [
    0.3010 0.7450 0.9330
    0.9290 0.6940 0.1250
    0.0000 0.5000 0.0000
];

fig = figure('Color','w');
tl = tiledlayout(4,nVp,'TileSpacing','compact','Padding','compact');

h_NL = gobjects(nVp,1);
h_L  = gobjects(nVp,1);

for r = 1:4
    for iv = 1:nVp

        nexttile;
        hold on; box on;

        t_NL  = CompareResponses{iv}.t_NL;
        dx_NL = CompareResponses{iv}.dx_NL;

        t_L  = CompareResponses{iv}.t_L;
        dx_L = CompareResponses{iv}.dx_L;

        switch r
            case 1
                y_NL = dx_NL(:,1)/1e5;
                y_L  = dx_L(:,1)/1e5;
                ylab = '\Delta p_1 [bar]';

            case 2
                y_NL = dx_NL(:,2)/1e5;
                y_L  = dx_L(:,2)/1e5;
                ylab = '\Delta p_2 [bar]';

            case 3
                y_NL = dx_NL(:,3)*1e3;
                y_L  = dx_L(:,3)*1e3;
                ylab = '\Delta x_p [mm]';

            case 4
                y_NL = dx_NL(:,4)*1e3;
                y_L  = dx_L(:,4)*1e3;
                ylab = '\Delta v_p [mm/s]';
        end

        c_NL = colors_NL(iv,:);
        c_L  = colors_L(iv,:);

        h_NL(iv) = plot(t_NL,y_NL,'-', ...
            'Color',c_NL, ...
            'LineWidth',1.5);

        h_L(iv) = plot(t_L,y_L,'--', ...
            'Color',c_L, ...
            'LineWidth',1.5);

        yline(0,'k:','LineWidth',1.0,'HandleVisibility','off');

        if r == 1
            title(sprintf('v_{p0} = %.1f mm/s',vp0_vec_transient(iv)*1e3), ...
                'Interpreter','tex');
        end

        if iv == 1
            ylabel(ylab,'Interpreter','tex');
        end

        if r == 4
            xlabel('Time [s]');
        end

        xlim([0 1]);

    end
end

sgtitle(sprintf('Nonlinear vs linear, p_s = %d bar', ps_ref_bar), ...
    'Interpreter','tex', ...
    'FontName','Courier New', ...
    'FontWeight','bold');

h_leg = [h_NL(:); h_L(:)];
labels = {};

for iv = 1:nVp
    labels{end+1} = sprintf('NL, v_{p0} = %.1f mm/s', vp0_vec_transient(iv)*1e3);
end

for iv = 1:nVp
    labels{end+1} = sprintf('L, v_{p0} = %.1f mm/s', vp0_vec_transient(iv)*1e3);
end

tl.Position(2) = 0.15;
tl.Position(4) = 0.75;

lgd = legend(h_leg, labels, ...
    'Orientation','horizontal', ...
    'NumColumns',3, ...
    'Interpreter','tex');

lgd.Box = 'on';
lgd.FontName = 'Courier New';
lgd.Units = 'normalized';
lgd.Position(1) = 0.5 - lgd.Position(3)/2;
lgd.Position(2) = -0.075;

exportgraphics(fig, ...
    fullfile(figure_path, 'fig_11_part2a_nonlinear_vs_linear_transient.pdf'), ...
    'ContentType', 'vector');

%% 24. Save Task 2(c) data

task2c_data = struct();
task2c_data.par = par;
task2c_data.ps_ref_bar = ps_ref_bar;
task2c_data.ps_ref = ps_ref;
task2c_data.xv0_compare = xv0_compare;
task2c_data.xop_cmp = xop_cmp;
task2c_data.A_cmp = A_cmp;
task2c_data.eig_cmp = eig_cmp;
task2c_data.CompareResponses = CompareResponses;
task2c_data.CompareTable = CompareTable;

task2c_data.coefficients.dp1_ref = dp1_ref;
task2c_data.coefficients.dp2_ref = dp2_ref;
task2c_data.coefficients.Kq1 = Kq1;
task2c_data.coefficients.Kq2 = Kq2;
task2c_data.coefficients.Kc1 = Kc1;
task2c_data.coefficients.Kc2 = Kc2;

save(fullfile(data_path, 'part2a_task2c_nonlinear_vs_linear.mat'), 'task2c_data');

%% 25. Task 3 valve coefficient behavior settings

% The valve coefficients are evaluated as functions of spool position. For
% the symmetric cylinder considered here, the two chamber reference pressure
% drops are equal in the ideal balanced condition.

nSweep = 300;

xv_sweep = linspace(0, xv_max, nSweep);      % spool position [m]
xv_sweep_um = xv_sweep*1e6;                  % spool position [um]
xv_sweep_percent = xv_sweep/xv_max*100;      % spool position [%]

Kq_map = NaN(nP,nSweep);
Kc_map = NaN(nP,nSweep);
Kp_map = NaN(nP,nSweep);

CoeffTask3Summary = [];

xv_report_frac = [0 0.10 0.25 0.40 1.00];   % selected openings for table [-]

%% 26. Task 3 valve coefficient sweep

for ip = 1:nP

    ps = ps_vec(ip);

    P10 = (ps + par.m*par.g/par.A1)/2;
    P20 = (ps - par.m*par.g/par.A2)/2;

    dp1_ref = ps - P10;
    dp2_ref = P20;
    dp_ref = dp1_ref;

    Kq = par.Cq*par.w*sqrt((2/par.rho)*dp_ref);

    for k = 1:nSweep

        xv0 = xv_sweep(k);
        Kc = par.Cq*par.w*xv0/(2*sqrt(par.rho*dp_ref));

        if xv0 == 0
            Kp = Inf;
        else
            Kp = Kq/Kc;
        end

        Kq_map(ip,k) = Kq;
        Kc_map(ip,k) = Kc;
        Kp_map(ip,k) = Kp;

    end

    for rr = 1:numel(xv_report_frac)

        xv0_r = xv_report_frac(rr)*xv_max;
        Kc_r = par.Cq*par.w*xv0_r/(2*sqrt(par.rho*dp_ref));

        if xv0_r == 0
            Kp_r = Inf;
        else
            Kp_r = Kq/Kc_r;
        end

        CoeffTask3Summary = [CoeffTask3Summary; ...
            ps_vec_bar(ip), ...
            xv_report_frac(rr)*100, ...
            xv0_r*1e6, ...
            dp1_ref/1e5, ...
            dp2_ref/1e5, ...
            dp_ref/1e5, ...
            Kq, Kc_r, Kp_r];

    end

end

CoeffTask3Table = array2table(CoeffTask3Summary, ...
    'VariableNames',{ ...
    'ps_bar','xv_percent','xv_um', ...
    'dp1ref_bar','dp2ref_bar','dpref_used_bar', ...
    'Kq','Kc','Kp'});

disp(' ');
disp('Task 3 - Valve coefficient table');
disp(CoeffTask3Table);

writetable(CoeffTask3Table, fullfile(data_path, 'part2a_task3_valve_coefficients.csv'));

%% 27. Task 3 valve coefficient plots

fig = figure('Color','w');
tl = tiledlayout(3,1,'TileSpacing','compact','Padding','compact');

tl.Position(2) = 0.17;
tl.Position(4) = 0.76;

colors = [
    0.0000 0.4470 0.7410
    0.8500 0.3250 0.0980
    0.4660 0.6740 0.1880
];

nexttile;
hold on; box on;

for ip = 1:nP
    plot(xv_sweep_percent, Kq_map(ip,:), ...
        '-', ...
        'Color', colors(ip,:), ...
        'LineWidth', 1.6, ...
        'DisplayName', sprintf('p_s = %d bar', ps_vec_bar(ip)));
end

ylabel('K_q [(m^3/s)/m]', 'Interpreter','tex');
title('Valve flow gain coefficient K_q', 'Interpreter','tex');
xlim([0 100]);
ylim([0.1 0.35]);

nexttile;
hold on; box on;

for ip = 1:nP
    plot(xv_sweep_percent, Kc_map(ip,:), ...
        '-', ...
        'Color', colors(ip,:), ...
        'LineWidth', 1.6, ...
        'DisplayName', sprintf('p_s = %d bar', ps_vec_bar(ip)));
end

ylabel('K_c [(m^3/s)/Pa]', 'Interpreter','tex');
title('Valve pressure-flow coefficient K_c', 'Interpreter','tex');
xlim([0 100]);

nexttile;
hold on; box on;

for ip = 1:nP

    Kp_plot = Kp_map(ip,:);
    Kp_plot(isinf(Kp_plot)) = NaN;

    plot(xv_sweep_percent, Kp_plot/1e5, ...
        '-', ...
        'Color', colors(ip,:), ...
        'LineWidth', 1.6, ...
        'DisplayName', sprintf('p_s = %d bar', ps_vec_bar(ip)));

end

xlabel('Spool opening x_v / x_{v,max} [%]', 'Interpreter','tex');
ylabel('K_p [bar/m]', 'Interpreter','tex');
title('Pressure sensitivity K_p = K_q/K_c', 'Interpreter','tex');
xlim([0 100]);

ax_leg = axes(fig,'Position',[0 0 1 1],'Visible','off');
hold(ax_leg,'on');

h = [];
labels = {};

for ip = 1:nP

    h(end+1) = plot(ax_leg,NaN,NaN,'-', ...
        'Color',colors(ip,:), ...
        'LineWidth',2.0);

    labels{end+1} = sprintf('p_s = %d bar', ps_vec_bar(ip));

end

lgd = legend(ax_leg, h, labels, ...
    'Orientation','horizontal', ...
    'NumColumns',3, ...
    'Interpreter','tex');

lgd.Box = 'on';
lgd.FontName = 'Courier New';
lgd.Position = [0.30 0.03 0.40 0.05];

exportgraphics(fig, ...
    fullfile(figure_path, 'fig_12_part2a_valve_coefficients.pdf'), ...
    'ContentType', 'vector');

%% 28. Save Task 3 data

task3_data = struct();
task3_data.par = par;
task3_data.xv_max = xv_max;
task3_data.ps_vec_bar = ps_vec_bar;
task3_data.ps_vec = ps_vec;
task3_data.xv_sweep_m = xv_sweep;
task3_data.xv_sweep_um = xv_sweep_um;
task3_data.xv_sweep_percent = xv_sweep_percent;
task3_data.Kq_map = Kq_map;
task3_data.Kc_map = Kc_map;
task3_data.Kp_map = Kp_map;
task3_data.CoeffTask3Table = CoeffTask3Table;

save(fullfile(data_path, 'part2a_task3_valve_coefficients.mat'), 'task3_data');

%% 29. Save complete Part II(a) data

part2a_data = struct();
part2a_data.par = par;
part2a_data.xv_max = xv_max;
part2a_data.ps_vec_bar = ps_vec_bar;
part2a_data.ps_vec = ps_vec;
part2a_data.xv_frac = xv_frac;
part2a_data.vp0_vec_transient = vp0_vec_transient;
part2a_data.task1 = task1_data;
part2a_data.task2a = task2a_data;
part2a_data.task2b = task2b_data;
part2a_data.task2c = task2c_data;
part2a_data.task3 = task3_data;

part2a_file = fullfile(data_path, 'part2a_complete_results.mat');
save(part2a_file, 'part2a_data');

disp(' ');
disp('Part II(a) complete data saved');
fprintf('%s\n', part2a_file);

%% 30. Local function for operating-point nonlinear model

function dx = cylinder_nl_task1(~,x,ps,xv0,par)

    p1 = x(1);
    p2 = x(2);
    xp = x(3);
    vp = x(4);

    V1 = par.V01 + par.A1*xp;
    V2 = par.V02 - par.A2*xp;

    % Effective pressures are used only in the valve orifice equations.
    % This avoids non-physical square roots if the solver slightly
    % overshoots below tank pressure or above supply pressure.
    p1_eff = min(max(p1,0),ps);
    p2_eff = max(p2,0);

    dp_s1 = ps - p1_eff;
    dp_2t = p2_eff;

    qL1 = par.Cq*par.w*xv0*sqrt((2/par.rho)*dp_s1);
    qL2 = par.Cq*par.w*xv0*sqrt((2/par.rho)*dp_2t);

    dp1dt = par.beta*(qL1 - par.A1*vp)/V1;
    dp2dt = par.beta*(-qL2 + par.A2*vp)/V2;

    % Once chamber 2 reaches the tank boundary, negative pressure drift is
    % prevented in the operating-point search.
    if p2 <= 0 && dp2dt < 0
        dp2dt = 0;
    end

    dxpdt = vp;

    % p2_eff avoids artificial suction forces in the static point search.
    dvpdt = ...
        (par.A1/par.m)*p1 ...
      - (par.A2/par.m)*p2_eff ...
      - (par.Kf/par.m)*xp ...
      - (par.Df/par.m)*vp ...
      - par.g;

    dx = [dp1dt; dp2dt; dxpdt; dvpdt];

end

%% 31. Local function for transient nonlinear model

function dx = cylinder_nl_transient(~,x,ps,xv0,par)

    p1 = x(1);
    p2 = x(2);
    xp = x(3);
    vp = x(4);

    V1 = par.V01 + par.A1*xp;
    V2 = par.V02 - par.A2*xp;

    % A small lower volume limit only prevents division by zero. The
    % transient simulation itself is not stopped if the state approaches
    % the physical stroke boundary.
    Vmin = 1e-9;
    V1 = max(V1,Vmin);
    V2 = max(V2,Vmin);

    % Signed pressure drops avoid complex square roots and allow small
    % negative pressure excursions during the perturbation simulations.
    dp_s1 = ps - p1;
    dp_2t = p2;

    qL1 = par.Cq*par.w*xv0*sign(dp_s1)*sqrt((2/par.rho)*abs(dp_s1));
    qL2 = par.Cq*par.w*xv0*sign(dp_2t)*sqrt((2/par.rho)*abs(dp_2t));

    dp1dt = par.beta*(qL1 - par.A1*vp)/V1;
    dp2dt = par.beta*(-qL2 + par.A2*vp)/V2;

    dxpdt = vp;

    % Raw pressures are kept in the mechanical equation to make the
    % perturbation dynamics continuous around the operating point.
    dvpdt = ...
        (par.A1/par.m)*p1 ...
      - (par.A2/par.m)*p2 ...
      - (par.Kf/par.m)*xp ...
      - (par.Df/par.m)*vp ...
      - par.g;

    dx = [dp1dt; dp2dt; dxpdt; dvpdt];

end
