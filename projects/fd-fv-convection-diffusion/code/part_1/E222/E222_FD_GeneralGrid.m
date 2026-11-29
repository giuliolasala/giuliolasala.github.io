%% *****************************************************************************
% E222_FD_GeneralGrid:
%   Convergence/accuracy study of a 5-point centered finite-difference scheme
%   for the first derivative on NON-uniform (tanh-clustered) grids.
%
%   Test problem:
%     f(x)  = 1/(1+25 x^2)   
%     f'(x) = -50 x / (1+25 x^2)^2     (exact derivative)
%
%   Main goals:
%     (i)  Measure how the maximum interior error changes with refinement N
%          for a fixed 5-point centered stencil (a=b=2).
%     (ii) Investigate how clustering nodes near x=0 (via a tanh mapping)
%          influences accuracy compared with an (almost) uniform grid.
%
%   What the script does:
%     1) For each clustering factor C and each grid size N (odd):
%        - Builds a symmetric grid on [-1,1] using a tanh stretching map.
%        - Computes grid metrics (dx_min, dx_max, dx_avg).
%        - Approximates f'(x) at interior points using 5-point FD weights
%          computed locally for the non-uniform stencil.
%        - Stores max interior error.
%     2) Fits a log-log slope of ERROR vs N.
%     3) Produces plots:
%        - max error vs N with fitted trend lines
%        - spacing distribution Δx on the finest grid (clustering visualization)
%        - derivative comparison on the finest grid (uniform-ish vs clustered)
%
% Notes:
%   - The FD stencil is applied only on interior points i = a+1 ... n-b
%     (boundaries excluded). This isolates interior accuracy and avoids
%     one-sided boundary stencils.
%   - Because the grid is non-uniform, weights are recomputed at every i
%     using fdcoeff_1d_generalgrid(x(idx), x(i)).
%
% Author   : Giulio La Sala
% Version  : final (21/03/2026)
%*******************************************************************************

%% Housekeeping
clc; close all; clear;

%% Paths (portable project structure)
baseDir = fileparts(mfilename('fullpath'));
addpath(fullfile(baseDir,'..','..','common_functions'));

plotDir = fullfile(baseDir,'plot');
if ~exist(plotDir,'dir')
    mkdir(plotDir);
end

%% Input
N  = [ 15 45 135 405 ];       % number of grid points (must be odd)
C  = [eps 0.5 1.5 2.5];       % clustering parameter (eps ~ nearly uniform)

%% Problem definition and storage
fun   = @(x) 1./(1+25*x.^2);                  % f(x)
dfun  = @(x) -50.*x./(1+25*x.^2).^2;          % exact derivative f'(x)

a     = 2;                                    % stencil points to the left  (5-pt centered)
b     = 2;                                    % stencil points to the right (5-pt centered)

nC    = length(C);
nN    = length(N);

ERROR = zeros(nC, nN);                        % max interior error for each (C,N)
ROC   = zeros(nC, 1);                         % fitted slope p in log(ERROR) ~ p log(N) + const
TL    = zeros(nC, nN);                        % fitted trend-line values at the sampled N

% Grid spacing metrics
DXmin = zeros(nC, nN);                        % smallest spacing in each grid
DXmax = zeros(nC, nN);                        % largest  spacing in each grid
DXavg = zeros(nC, nN);                        % mean spacing in each grid

% Store finest-grid fields for plotting
storeN      = N(end);
x_store     = cell(nC,1);
df_exact_st = cell(nC,1);
df_fd_st    = cell(nC,1);

%% Compute FD derivative on non-uniform grids and measure errors
for i2 = 1:nC                                 % loop over clustering factors
    c = C(i2);

    for i1 = 1:nN                             % loop over grid sizes
        n = N(i1);

        % --- Build a symmetric tanh-clustered grid on [-1,1] ---
        nn = (n-1)/2 + 1;                     % points in half-grid including the center
        ds = 1/(nn-1);                        % uniform spacing in computational coordinate s
        s  = (0:nn-1)' * ds;                  % s ∈ [0,1]

        % Stretching map: xi ∈ [0,1]; larger c → stronger clustering near s=0
        xi = tanh(c*s)/tanh(c);

        % Map to physical x:
        x = zeros(n,1);
        x(1:nn,1)        = -1 + xi;                 % [-1,0]
        x(nn+1:2*nn-1,1) =  1 - xi(nn-1:-1:1,1);    % (0,1] 

        % --- Grid metrics for reporting ---
        dxv = diff(x);
        DXmin(i2,i1) = min(dxv);
        DXmax(i2,i1) = max(dxv);
        DXavg(i2,i1) = mean(dxv);

        % --- FD approximation of f'(x) using a 5-point centered stencil ---
        dnum = nan(n,1);                      % numerical derivative (only interior filled)
        dexa = dfun(x);                       % exact derivative at all points

        % Interior indices: i = a+1 ... n-b → i = 3 ... n-2 for a=b=2
        for i = (a+1):(n-b)
            idx = (i-a):(i+b);                % stencil indices: i-2..i+2

            % Compute FD weights for a general (non-uniform) stencil around x(i).
            W = fdcoeff_1d_generalgrid(x(idx), x(i));
            w = W(2,:);

            % Apply weights to f values on the stencil
            dnum(i) = w * fun(x(idx));
        end

        % --- Max error on interior points only ---
        Iint = (a+1):(n-b);
        ERROR(i2,i1) = max(abs(dnum(Iint) - dexa(Iint)));

        % --- Store finest-grid data for plots ---
        if n == storeN
            x_store{i2}     = x;
            df_exact_st{i2} = dexa;
            df_fd_st{i2}    = dnum;
        end
    end
end

%% Fit apparent convergence vs N (log-log slope)
% Model: log(E) = p*log(N) + const  → E ~ N^p
for i2 = 1:nC
    p = polyfit(log(N(:)), log(ERROR(i2,:).'), 1);
    ROC(i2) = p(1);
    TL(i2,:) = exp(p(2)) * (N.^p(1));
end

%% Print summary table
fprintf('\n===================== Convergence Study Summary =====================\n');
fprintf('Function: f(x) = 1/(1+25 x^2) on [-1,1]\n');
fprintf('FD scheme: 5-point centered stencil (a=b=2) on non-uniform grids\n');
fprintf('Error norm: max |df_FD - df_exact| on INTERIOR points only\n');
fprintf('Fit: log(E) ~ p log(N) + const,  p < 0,  apparent order ~ -p\n');
fprintf('\n---------------------------------------------------------------------\n');

for i2 = 1:nC
    fprintf('\nClustering factor C = %.3g\n', C(i2));
    fprintf('  Fitted slope vs N:  %.4f  (apparent order ~ %.4f)\n', ROC(i2), -ROC(i2));

    header = sprintf('\n    %6s  %12s  %12s  %12s  %12s\n', 'N','dx_min','dx_max','dx_avg','ERROR');
    fprintf(header);
    fprintf('    %s\n', repmat('-',1,length(header)-1));

    for i1 = 1:nN
        fprintf('    %6d  %12.4e  %12.4e  %12.4e  %12.4e\n', ...
            N(i1), DXmin(i2,i1), DXmax(i2,i1), DXavg(i2,i1), ERROR(i2,i1));
    end
    fprintf('\n --------------------------------------------------------------------------\n');
end

%% Plots

% Figure 1: Max error vs N (log-log) + fitted tendency lines
fig1 = figure(1); clf(fig1); hold on; box on;
set(fig1,'Color','w');

h = gobjects(nC,1);
for i2 = 1:nC
    h(i2) = loglog(N, ERROR(i2,:), 'o-', 'LineWidth', 1.5);
    loglog(N, TL(i2,:), '--', 'LineWidth', 1.2, 'HandleVisibility','off');
end

xlabel('N');
ylabel('max | df_{FD} - df_{exact} |  (interior)');
title('5-pt FD: error vs N (uniform-ish vs tanh-clustered grids)');

leg = cell(1,nC);
for i2 = 1:nC
    leg{i2} = sprintf('C=%.3g, slope=%.2f (order~%.2f)', C(i2), ROC(i2), -ROC(i2));
end
legend(h, leg, 'Location','northeast');

filename_1 = fullfile(plotDir,'E222_01_Error_vs_N');
PlotToFileColorPDF(gcf, filename_1, 16, 10);

% Figure 2: Grid spacing distribution on the finest grid
fig2 = figure(2); clf(fig2); hold on; box on;
set(fig2,'Color','w');

for i2 = 1:nC
    x  = x_store{i2};
    dx = diff(x);
    xmid = 0.5*(x(1:end-1) + x(2:end));
    plot(xmid, dx, 'o-', 'LineWidth', 1.2);
end

xlabel('x (midpoint of cell)');
ylabel('\Delta x');
title(sprintf('Grid spacing \\Deltax on finest grid (N=%d)', storeN));
legend(arrayfun(@(cc) sprintf('C=%.3g',cc), C, 'UniformOutput', false), 'Location','southeast');

filename_2 = fullfile(plotDir,'E222_02_GridSpacing_Finest');
PlotToFileColorPDF(gcf, filename_2, 16, 10);

% Figure 3: Derivative comparison on finest grid for two representative cases
% Case A: nearly uniform grid (C=eps)
% Case B: strongest clustering (largest C)
i2_uniform = 1;
i2_cluster = nC;

fig3 = figure(3); clf(fig3);
set(fig3,'Color','w');

xU  = x_store{i2_uniform};
dEU = df_exact_st{i2_uniform};
dFU = df_fd_st{i2_uniform};

xC  = x_store{i2_cluster};
dEC = df_exact_st{i2_cluster};
dFC = df_fd_st{i2_cluster};

IU = (a+1):(length(xU)-b);
IC = (a+1):(length(xC)-b);

subplot(2,1,1); hold on; box on;
plot(xU, dEU, 'LineWidth', 1.5);
plot(xU(IU), dFU(IU), '--', 'LineWidth', 1.5);
xlabel('x'); ylabel('df/dx');
title(sprintf('Derivative on finest grid N=%d (C=%.3g (≈ uniform-ish)', storeN, C(i2_uniform)));
legend('Exact','FD (interior only)','Location','southeast');

subplot(2,1,2); hold on; box on;
plot(xC, dEC, 'LineWidth', 1.5);
plot(xC(IC), dFC(IC), '--', 'LineWidth', 1.5);
xlabel('x'); ylabel('df/dx');
title(sprintf('Derivative on finest grid N=%d (C=%.3g clustered)', storeN, C(i2_cluster)));
legend('Exact','FD (interior only)','Location','southeast');

filename_3 = fullfile(plotDir,'E222_03_Derivative_Finest_UniformVsClustered');
PlotToFileColorPDF(gcf, filename_3, 16, 10);
