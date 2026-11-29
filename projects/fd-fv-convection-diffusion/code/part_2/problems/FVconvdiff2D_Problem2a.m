%% *****************************************************************************
% File: FVconvdiff2D_Problem2a
%   Assessing global heat conservation and monitoring the trend of
%   the west-wall diffusive heat flux for the two-dimensional steady
%   convection-diffusion problem with corner flow.
%
%   The analysis is limited to the following convective velocity field and
%   boundary conditions:
%     2) Corner flow [u,v] = [-x, y]
%        - West wall : homogeneous Dirichlet condition, T = 0
%        - East wall : inhomogeneous Dirichlet condition, T = 1
%        - South wall: inhomogeneous Dirichlet condition, T = x
%        - North wall: homogeneous Neumann condition, dT/dy = 0
%
%   For each mesh size and for each finite volume convection scheme, the
%   discrete system A*T(:) = s(:) is solved directly using Matlab's
%   backslash operator in order to avoid iterative solver errors.
%
%   The script computes and stores:
%     - the global heat conservation residual (GHC),
%     - the west-wall diffusive heat flux DFwest.
%
%   The purpose is to:
%     - verify that global heat conservation is satisfied up to a very small
%       residual,
%     - study the trend of the west-wall diffusive flux as the mesh is refined.
%
% Input         :
%   N           : Vector with number of cells along x- and y-directions
%   L           : Side length of the square domain
%   Pe          : Global Peclet number
%   problem     : Problem identifier (must be set to 2 here)
%   FVSCHEME    : Array of finite volume convection schemes: ['cds'; 'uds']
%
% Output        :
%   - Table of DFwest and GHC values for all mesh sizes and schemes
%   - Plot of west-wall diffusive flux trend versus mesh size
%   - Plot of global heat conservation residual versus mesh size
%   - Plot of the reconstructed solution field at the representative grid
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Housekeeping
clear; close all; clc

%% User inputs
% Mesh sizes: number of control volumes in both x and y directions
N = round(logspace(1,3,13));

% Physical and problem parameters
L       = 1;          % Domain side length
Pe      = 10;         % Global Peclet number
problem = 2;          % Corner-flow case

% Finite volume convection schemes to be tested
FVSCHEME = ['cds'; 'uds'];

%% Script controls
% Dedicated printing for this problem
doPrintProblem = true;

% Plot saving options
savePlots    = true;
outputFolder = 'problem2a';

% Representative grid used for optional standard solver plots and for the
% final field visualization
nRepresentative = N(end);

% Optional standard plots produced through FVconvdiff2D_print_plot
saveSolverPlotsAllCases       = false;
saveSolverPlotsRepresentative = true;
solverPlotSelection           = [1 5];   
doSolverDiagnostics           = false;

% Plotting style for mesh-refinement curves
useSemilogxForN = true;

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

%Output directory
outRoot = fullfile(part2Dir, 'output', outputFolder);
if savePlots && exist(outRoot,'dir') ~= 7
    mkdir(outRoot);
end

%% Basic consistency checks
if problem ~= 2
    error('This script is only intended for problem = 2 (corner flow case).');
end

%% Initialization 
nCases   = numel(N);
nSchemes = size(FVSCHEME,1);

% Main quantities of interest
GHC    = zeros(nCases, nSchemes);   % global heat conservation residual
DFwest = zeros(nCases, nSchemes);   % west-wall diffusive flux

% Storage for one representative solution per scheme
Trep   = cell(1, nSchemes);
TTrep  = cell(1, nSchemes);
Arep   = cell(1, nSchemes);
srep   = cell(1, nSchemes);
CFrep  = cell(1, nSchemes);
DFrep  = cell(1, nSchemes);
GHCrep = cell(1, nSchemes);

%% Main loop over schemes and mesh resolutions
% For each FV scheme and each mesh resolution:
%   1) assemble the linear system,
%   2) solve it directly,
%   3) post-process wall fluxes and global conservation,
%   4) store the quantities of interest.

for i1 = 1:nSchemes
    fvscheme = strtrim(lower(FVSCHEME(i1,:)));

    for i2 = 1:nCases
        n = N(i2);

        % Assemble the finite volume linear system and solve it directly
        [A,s] = FVconvdiff2D_preprocess(n, L, Pe, problem, fvscheme);
        Tvec  = A \ s(:);
        T     = reshape(Tvec, [n n]);

        % Post-process reconstructed field, fluxes, and conservation residual
        [TT, ghc, CF, DF] = FVconvdiff2D_postprocess(T, n, L, Pe, problem, fvscheme);

        % Store quantities of interest
        GHC(i2,i1)    = ghc;
        DFwest(i2,i1) = DF(1);   % DF = [W E S N], so west wall is entry 1

        % Store the representative case for later visualization/output
        if saveSolverPlotsRepresentative && (n == nRepresentative)
            Trep{i1}   = T;
            TTrep{i1}  = TT;
            Arep{i1}   = A;
            srep{i1}   = s;
            CFrep{i1}  = CF;
            DFrep{i1}  = DF;
            GHCrep{i1} = ghc;
        end

        % Optional standard solver plots
        if saveSolverPlotsAllCases || (saveSolverPlotsRepresentative && (n == nRepresentative))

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
                'outputFolder',   outputFolder, ...
                'closeAfterSave', true);

            FVconvdiff2D_print_plot( ...
                T, TT, A, s, solve_time, iter, relres, ...
                n, L, Pe, problem, fvscheme, 'direct', resHist, ...
                CF, DF, ghc, opts);
        end
    end
end

%% Print
if doPrintProblem
    fprintf('\n================================ PROBLEM 2a SUMMARY =================================\n');
    fprintf('Corner flow (problem = 2), Pe = %.6g, L = %.6g\n', Pe, L);
    
    fprintf('\n %7s', 'n');
    for i1 = 1:nSchemes
        fprintf('%20s', [upper(strtrim(FVSCHEME(i1,:))) ' DFwest']);
    end
    for i1 = 1:nSchemes
        fprintf('%18s', [upper(strtrim(FVSCHEME(i1,:))) ' GHC']);
    end
    fprintf('\n%4s%s\n', '', repmat('-', 1, 80));

    for i2 = 1:nCases
        fprintf('%8d', N(i2));
        for i1 = 1:nSchemes
            fprintf('%20.6e', DFwest(i2,i1));
        end
        for i1 = 1:nSchemes
            fprintf('%18.6e', GHC(i2,i1));
        end
        fprintf('\n');
    end

    fprintf('=====================================================================================\n');
end

%% Plots
% (1) DFwest trend versus n 
% A logarithmic y-axis is used in order to display small conservation
% residuals more clearly.

figure(201); clf
set(gcf,'Color','w');
set(gcf,'InvertHardcopy','off');
ax = gca;

if useSemilogxForN
    h1 = semilogx(ax, N, DFwest(:,1), 'o-', 'LineWidth', 1.5); hold on
    h2 = semilogx(ax, N, DFwest(:,2), 's-', 'LineWidth', 1.5);
else
    h1 = plot(ax, N, DFwest(:,1), 'o-', 'LineWidth', 1.5); hold on
    h2 = plot(ax, N, DFwest(:,2), 's-', 'LineWidth', 1.5);
end

xlabel('n');
ylabel('DF_{west}');
title(sprintf('Problem 2a: west-wall diffusive flux trend with mesh refinement (Pe = %g)', Pe));
legend(ax, [h1 h2], {'CDS','UDS'}, 'Location', 'southeast');

if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig201_DFwest_vs_n.pdf'), 16, 12);
end

% (2) |GHC| versus n
% A logarithmic y-axis is used in order to display small conservation
% residuals more clearly.

figure(202); clf
set(gcf,'Color','w');
set(gcf,'InvertHardcopy','off');
ax = gca;

if useSemilogxForN
    h1 = semilogx(ax, N, abs(GHC(:,1)), 'o-', 'LineWidth', 1.5); hold on
    h2 = semilogx(ax, N, abs(GHC(:,2)), 's-', 'LineWidth', 1.5);
else
    h1 = plot(ax, N, abs(GHC(:,1)), 'o-', 'LineWidth', 1.5); hold on
    h2 = plot(ax, N, abs(GHC(:,2)), 's-', 'LineWidth', 1.5);
end

set(gca,'YScale','log');
xlabel('n');
ylabel('|GHC|');
title(sprintf('Problem 2a: global heat conservation residual |GHC| versus n (Pe = %g)', Pe));
legend(ax, [h1 h2], {'CDS','UDS'}, 'Location', 'southeast');

if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig202_absGHC_vs_n.pdf'), 16, 12);
end

% (3) Representative solution field
% Display the reconstructed temperature field TT at the representative mesh
% for both CDS and UDS.

figure(203); clf
set(gcf,'Color','w');
set(gcf,'InvertHardcopy','off');
 
dx = L / nRepresentative;
xc = dx/2 : dx : (L - dx/2);
xt = [0 xc L];
[Xt, Yt] = meshgrid(xt);

for i1 = 1:nSchemes
    if isempty(TTrep{i1})
        continue
    end

    ax = subplot(1,2,i1);
    hold(ax,'on');

    contourf(ax, Xt, Yt, TTrep{i1}, 20, 'LineColor', 'none');
    axis(ax,'equal');
    axis(ax,'tight');
    colorbar(ax);
    xlabel(ax,'x');
    ylabel(ax,'y');
    title(ax, sprintf('%s: reconstructed field TT (n = %d)', ...
        upper(strtrim(FVSCHEME(i1,:))), nRepresentative));
end

if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig203_TT_field_representative.pdf'), 16, 12);
end