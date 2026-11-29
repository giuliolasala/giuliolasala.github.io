%% *****************************************************************************
% File: FVconvdiff2D_Problem1a
%   Computing convergence rates to the exact solution of the one-dimensional 
%   steady convection-diffusion problem using a two-dimensional cell-centered 
%   finite volume discretization on a square Cartesian mesh.
%
%   The analysis is limited to the following convective velocity field and
%   boundary conditions:
%     1) Uniform flow [u,v] = [1,0]
%        - West wall : homogeneous Dirichlet condition,  T = 0
%        - East wall : inhomogeneous Dirichlet condition, T = 1
%        - South wall: homogeneous Neumann condition, dT/dy = 0
%        - North wall: homogeneous Neumann condition, dT/dy = 0
%
%   The discrete linear system A*T(:) = s(:) is solved directly with Matlab's
%   backslash operator in order to eliminate iterative solver errors.
%
%   For each mesh size and for each finite volume convection scheme, the script
%   computes:
%     (1) the discretization error with respect to the exact 1D solution,
%         replicated over the full 2D field;
%     (2) a numerical truncation residual obtained by evaluating the discrete
%         operator on the exact sampled solution.
%
% Input         :
%   N           : Vector with number of cells along x- and y-directions,
%                 e.g. N = [10 25 50 100 200]
%   L           : Side length of the square domain
%   Pe          : Global Peclet number (set here to 10)
%   problem     : Problem identifier (must be set to 1 for this script)
%   FVSCHEME    : Array with finite volume convection schemes: ['cds'; 'uds']
%
% Output        :
%   - Tables of discretization errors and truncation residuals
%   - Fitted convergence rates for CDS and UDS
%   - Plot of maximum discretization error versus n and h
%   - Plot of maximum truncation residual versus n and h
%   - Optional compact plot of centerline solutions against the exact solution
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Housekeeping
clear; close all; clc

%% User inputs 
% Mesh sizes (number of control volumes per spatial direction)
N = [10 25 50 100 200];

% Physical / numerical parameters
L       = 1;                  % Domain side length
Pe      = 10;                 % Global Peclet number
problem = 1;                  % Uniform-flow problem

% Finite volume convection schemes to be tested
FVSCHEME = ['cds'; 'uds'];

% Exact 1D solution evaluated at cell-center x-locations
Texact = @(Pe,x,L) (exp(Pe*x./L) - 1) ./ (exp(Pe) - 1);

%% Script controls
% Printing controls
doPrintSummary = true;

% Plot saving controls
savePlots   = true;
outputLabel = 'problem1a';

% Optional generation of standard solver plots for each case
saveSolverPlotsForAllCases = true;

% Plot IDs passed to FVconvdiff2D_print_plot if enabled above
solverPlotSelection = 1:7;

% Solver diagnostic printing
doSolverDiagnostics = false;

%% Paths and setup
thisFile = mfilename('fullpath');
thisDir  = fileparts(thisFile);

part2Dir  = fileparts(thisDir);
solverDir = fullfile(part2Dir, 'solver');
commonDir = fullfile(part2Dir, '..', 'common_functions');

if exist(solverDir,'dir') ~= 7
    error('Cannot find solver at: %s', solverDir);
end
if exist(commonDir,'dir') ~= 7
    error('Cannot find common_functions at: %s', commonDir);
end

addpath(solverDir);
addpath(commonDir);

% Output directory 
outRoot = fullfile(part2Dir, 'output', outputLabel);
if savePlots && exist(outRoot,'dir') ~= 7
    mkdir(outRoot);
end

%% Basic consistency checks
if problem ~= 1
    error('This script is only intended for problem = 1 (uniform flow case).');
end

%% Initialization
nCases   = numel(N);
nSchemes = size(FVSCHEME,1);

% Discretization error: max norm over the full 2D field
ERROR = zeros(nCases, nSchemes);

% Numerical truncation residual: max norm of A*Texact_h - s
TRUNC = zeros(nCases, nSchemes);

% Fitted convergence rates with respect to h = L/n
ROCerr   = zeros(1, nSchemes);
ROCtrunc = zeros(1, nSchemes);

% Tendency lines evaluated on the sampled h-values
TLerr   = zeros(nCases, nSchemes);
TLtrunc = zeros(nCases, nSchemes);

%% Main loop over schemes and mesh resolutions
% For each finite volume scheme and each mesh:
%   1) assemble the discrete system,
%   2) solve it directly,
%   3) compute the full-field discretization error,
%   4) compute the discrete residual of the exact sampled solution.

for i1 = 1:nSchemes
    fvscheme = strtrim(lower(FVSCHEME(i1,:)));

    for i2 = 1:nCases
        n  = N(i2);
        dx = L / n;

        % Cell-center coordinates along x
        xc = dx/2 : dx : (L - dx/2);

        % Assemble and solve the linear system
        [A,s] = FVconvdiff2D_preprocess(n, L, Pe, problem, fvscheme);
        Tvec  = A \ s(:);
        T     = reshape(Tvec, [n n]);

        % Build the exact 1D solution sampled at the x cell centers
        Tex = Texact(Pe, xc, L);

        % Replicate the 1D exact solution over the entire 2D domain.
        % For the uniform-flow problem with homogeneous Neumann conditions
        % on the north and south walls, the exact solution depends on x only.
        Tex2D = repmat(Tex(:).', n, 1);

        % (1) Discretization error
        % Measure the maximum absolute error over the full 2D field.
        ERROR(i2,i1) = max(abs(T(:) - Tex2D(:)));

        % (2) Numerical truncation residual
        % Evaluate the discrete operator on the exact sampled solution.
        tau = A * Tex2D(:) - s(:);
        TRUNC(i2,i1) = max(abs(tau));

        % Optional: save standard post-processing plots for each case
        if saveSolverPlotsForAllCases
            [TT, GHC, CF, DF] = FVconvdiff2D_postprocess(T, n, L, Pe, problem, fvscheme);

            % Dummy solver diagnostics for direct solve
            solve_time = 0;
            iter       = 0;
            relres     = 0;
            resHist    = [];

            opts = struct( ...
                'doPrint',        doSolverDiagnostics, ...
                'plots',          solverPlotSelection, ...
                'savePlots',      true, ...
                'figSizeCm',      [16 12], ...
                'outputFolder',   outputLabel, ...
                'closeAfterSave', false);

            FVconvdiff2D_print_plot( ...
                T, TT, A, s, solve_time, iter, relres, ...
                n, L, Pe, problem, fvscheme, 'direct', resHist, CF, DF, GHC, opts);
        end
    end
end

%% Convergence analysis versus h
% The expected asymptotic behavior is assumed to be ~ C * h^p, with h = L / n
% hence: log10() ~ log10(C) + p*log10(h)
h = L ./ N(:);                        % Mesh size parameter
w = (N(:) ./ max(N)).^2;              % Weights favoring fine meshes

for i1 = 1:nSchemes
    x = log10(h);

    % Fit for discretization error
    yErr = log10(ERROR(:,i1));
    pErr = WLSpolyfit(x, yErr, 1, w);       % y = pErr(1)*x + pErr(2

    ROCerr(i1) = pErr(1);
    TLerr(:,i1) = 10.^polyval(pErr, x);

    % Fit for truncation residual
    yTrunc = log10(TRUNC(:,i1));
    pTrunc = WLSpolyfit(x, yTrunc, 1, w);   % y = pTrunc(1)*x + pTrunc(2)

    ROCtrunc(i1) = pTrunc(1);
    TLtrunc(:,i1) = 10.^polyval(pTrunc, x);
end

%% Print
if doPrintSummary
    fprintf('\n================================ PROBLEM 1a SUMMARY ================================\n');
    fprintf('Uniform flow, Pe = %.6g, L = %.6g\n', Pe, L);
    fprintf('Exact solution: T(x) = (exp(Pe*x/L)-1)/(exp(Pe)-1)\n');
    fprintf('Discrete problem solved with direct backslash solver.\n\n');

    fprintf('Discretization error definition:\n');
    fprintf('  ERROR = max |T_FV(x,y) - T_exact(x)| over the full 2D field\n\n');

    fprintf('Numerical truncation residual definition:\n');
    fprintf('  TRUNC = max |A*T_exact,h - s|\n\n');

    fprintf('Weighted fit model:\n');
    fprintf('  ~ C*h^p, with h = L/n\n\n');

    % Table header
    fprintf('%8s', 'n');
    for i1 = 1:nSchemes
        fprintf('%18s', ['ERR-' upper(strtrim(FVSCHEME(i1,:)))]);
    end
    for i1 = 1:nSchemes
        fprintf('%18s', ['TRUNC-' upper(strtrim(FVSCHEME(i1,:)))]);
    end
    fprintf('\n');

    % Table body
    for i2 = 1:nCases
        fprintf('%8d', N(i2));
        for i1 = 1:nSchemes
            fprintf('%18.6e', ERROR(i2,i1));
        end
        for i1 = 1:nSchemes
            fprintf('%18.6e', TRUNC(i2,i1));
        end
        fprintf('\n');
    end

    % Fitted global rates
    fprintf('\nFitted convergence orders based on discretization error:\n');
    for i1 = 1:nSchemes
        fprintf('  %s : p_err   = %.4f\n', upper(strtrim(FVSCHEME(i1,:))), ROCerr(i1));
    end

    fprintf('\nFitted convergence orders based on truncation residual:\n');
    for i1 = 1:nSchemes
        fprintf('  %s : p_trunc = %.4f\n', upper(strtrim(FVSCHEME(i1,:))), ROCtrunc(i1));
    end

    % Local slopes for discretization error
    fprintf('\nLocal slopes between successive meshes for discretization error:\n');
    for i1 = 1:nSchemes
        pLocalErr = diff(log(ERROR(:,i1))) ./ diff(log(h));
        fprintf('  %s : ', upper(strtrim(FVSCHEME(i1,:))));
        fprintf('%.3f  ', pLocalErr);
        fprintf('\n');
    end

    % Local slopes for truncation residual
    fprintf('\nLocal slopes between successive meshes for truncation residual:\n');
    for i1 = 1:nSchemes
        pLocalTrunc = diff(log(TRUNC(:,i1))) ./ diff(log(h));
        fprintf('  %s : ', upper(strtrim(FVSCHEME(i1,:))));
        fprintf('%.3f  ', pLocalTrunc);
        fprintf('\n');
    end
    fprintf('====================================================================================\n');
end
%% Plot 
% (1) Discretization error
% left  : max error versus number of cells n
% right : max error versus mesh size h = L/n

figure(101); clf
set(gcf,'Color','w');

% ---- Left subplot: error versus N
subplot(1,2,1)
loglog(N, ERROR(:,1), 'o-', 'LineWidth', 1.5); hold on
loglog(N, ERROR(:,2), 's-', 'LineWidth', 1.5);
loglog(N, TLerr(:,1), '--', 'LineWidth', 1.2);
loglog(N, TLerr(:,2), '--', 'LineWidth', 1.2);
xlabel('n');
ylabel('max discretization error');
title(sprintf('Error vs n (Pe=%g, L=%g)', Pe, L));
legend( ...
    sprintf('CDS data, p = %.2f', ROCerr(1)), ...
    sprintf('UDS data, p = %.2f', ROCerr(2)), ...
    'CDS tendency', ...
    'UDS tendency', ...
    'Location', 'southwest');

% ---- Right subplot: error versus h
subplot(1,2,2)
loglog(h, ERROR(:,1), 'o-', 'LineWidth', 1.5); hold on
loglog(h, ERROR(:,2), 's-', 'LineWidth', 1.5);
loglog(h, TLerr(:,1), '--', 'LineWidth', 1.2);
loglog(h, TLerr(:,2), '--', 'LineWidth', 1.2);
xlabel('h');
ylabel('max discretization error');
title(sprintf('Error vs h (Pe=%g, L=%g)', Pe, L));
legend( ...
    sprintf('CDS data, p = %.2f', ROCerr(1)), ...
    sprintf('UDS data, p = %.2f', ROCerr(2)), ... 
    'CDS tendency', ...
    'UDS tendency', ...
    'Location', 'southeast');

if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig101_DiscretizationError_vs_n_and_h.pdf'), 20, 10);
end

% (2) Truncation residual
figure(102); clf
set(gcf,'Color','w');

% ---- Left subplot: truncation residual versus N
subplot(1,2,1)
loglog(N, TRUNC(:,1), 'o-', 'LineWidth', 1.5); hold on
loglog(N, TRUNC(:,2), 's-', 'LineWidth', 1.5);
loglog(N, TLtrunc(:,1), '--', 'LineWidth', 1.2);
loglog(N, TLtrunc(:,2), '--', 'LineWidth', 1.2);
xlabel('n');
ylabel('max truncation residual');
title(sprintf('Truncation residual vs n (Pe=%g, L=%g)', Pe, L));
legend( ...
    sprintf('CDS data, p = %.2f', ROCtrunc(1)), ...
    sprintf('UDS data, p = %.2f', ROCtrunc(2)), ...
    'CDS tendency', ...
    'UDS tendency', ...
    'Location', 'southwest');

% ---- Right subplot: truncation residual versus h
subplot(1,2,2)
loglog(h, TRUNC(:,1), 'o-', 'LineWidth', 1.5); hold on
loglog(h, TRUNC(:,2), 's-', 'LineWidth', 1.5);
loglog(h, TLtrunc(:,1), '--', 'LineWidth', 1.2);
loglog(h, TLtrunc(:,2), '--', 'LineWidth', 1.2);
xlabel('h');
ylabel('max truncation residual');
title(sprintf('Truncation residual vs h (Pe=%g, L=%g)', Pe, L));
legend( ...
    sprintf('CDS data, p = %.2f', ROCtrunc(1)), ...
    sprintf('UDS data, p = %.2f', ROCtrunc(2)), ...
    'CDS tendency', ...
    'UDS tendency', ...
    'Location', 'northwest');

if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig102_TruncationResidual_vs_n_and_h.pdf'), 20, 10);
end

% (3) Centerline solutions vs exact
figure(103); clf
set(gcf,'Color','w');
set(gcf,'InvertHardcopy','off');

xZoom = [0.7 1.0];  

for i1 = 1:nSchemes
    fvscheme = strtrim(lower(FVSCHEME(i1,:)));
    ax = subplot(1,2,i1); hold(ax,'on');

    xlabel(ax, 'x');
    ylabel(ax, 'T');
    
    for i2 = 1:nCases
        n  = N(i2);
        dx = L / n;
        xc = dx/2 : dx : (L - dx/2);

        [A,s] = FVconvdiff2D_preprocess(n, L, Pe, problem, fvscheme);
        Tvec  = A \ s(:);
        T     = reshape(Tvec, [n n]);

        % Mid-height horizontal centerline
        jMid = ceil(n/2);
        plot(ax, xc, T(jMid,:), 'LineWidth', 1.8);
    end

    xExact = linspace(0, L, 800);
    plot(ax, xExact, Texact(Pe, xExact, L), 'k--', 'LineWidth', 1.5);

    xlim(ax, xZoom);
    ylim(ax, [0 1]);

    title(ax, sprintf('%s: centerline vs exact', upper(fvscheme)));

    leg = arrayfun(@(nn) sprintf('n=%d', nn), N, 'UniformOutput', false);
    leg{end+1} = 'Exact';
    legend(ax, leg, 'Location', 'northwest', 'FontSize', 9);
end



if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig103_CenterlineSolutions_vs_Exact.pdf'), 16, 12);
end
