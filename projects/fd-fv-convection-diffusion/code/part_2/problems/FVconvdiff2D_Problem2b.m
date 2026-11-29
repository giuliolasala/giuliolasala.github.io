%% *****************************************************************************
% File: FVconvdiff2D_Problem2b
%   Studying the variation of the west-wall diffusive heat flux as the Peclet 
%   number increases for the two-dimensional steady convection-diffusion 
%   problem with corner flow.
%
%   The analysis is limited to the following convective velocity field and
%   boundary conditions:
%     2) Corner flow [u,v] = [-x, y]
%        - West wall : homogeneous Dirichlet condition, T = 0
%        - East wall : inhomogeneous Dirichlet condition, T = 1
%        - South wall: inhomogeneous Dirichlet condition, T = x
%        - North wall: homogeneous Neumann condition, dT/dy = 0
%
%   For each Peclet number, mesh size, and finite volume convection scheme,
%   the discrete linear system A*T(:) = s(:) is assembled and solved directly
%   using Matlab's backslash operator in order to avoid iterative solver
%   errors.
%
%   The script computes:
%     - the west-wall diffusive heat flux DFwest as a function of Pe,
%     - optional reconstructed temperature fields TT at selected Peclet
%       numbers for qualitative visualization.
%
%   The main purpose is to monitor how DFwest varies with increasing Peclet
%   number and with mesh refinement.
%
% Input         :
%   N           : Vector with number of cells along x- and y-directions
%   L           : Side length of the square domain
%   PE          : Vector of Peclet numbers used in the parameter sweep
%   problem     : Problem identifier (must be set to 2 here)
%   FVSCHEME    : Array of finite volume convection schemes: ['cds'; 'uds']
%
% Output        :
%   - Tables of DFwest values for all Peclet numbers, mesh sizes, and schemes
%   - Plot of DFwest versus Peclet number
%   - Optional TT-field contour plots at selected low/mid/high Peclet values
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Housekeeping
clear; close all; clc

%% User inputs
% Mesh sizes: number of control volumes in both x and y directions
N = [25 50 100];

% Physical and problem parameters
L       = 1;                              % Domain side length
PE      = round(logspace(0,8,17));        % Peclet-number sweep
problem = 2;                              % Corner-flow problem

% Finite volume convection schemes to be tested
FVSCHEME = ['cds'; 'uds'];

%% Script controls
% Dedicated text output for this problem
doPrintProblem = true;

% Plot saving options
savePlots    = true;
outputFolder = 'problem2b';

% TT-field visualization controls
% If enabled, reconstructed temperature fields TT are saved at three
% representative Peclet numbers: low, mid, and high.
doTT_3Pe = true;

% Grid used for TT snapshots
nTT = N(end);

% Number of contour levels for TT plots
nLevels = 24;

% Indices of the selected Peclet numbers for TT visualization
iLow  = 1;
iMid  = round(numel(PE)/2);
iHigh = numel(PE);

% Selected Peclet numbers used for TT snapshots
PeSel = [PE(iLow), PE(iMid), PE(iHigh)];

% Optional standard solver plots produced through FVconvdiff2D_print_plot
saveSolverPlotsAllCases       = false;    % Save solver plots for every (scheme,n,Pe)
saveSolverPlotsRepresentative = false;    % Save solver plots only for one representative case

% Representative case for optional solver plots
nPlotRep  = nTT;
PePlotRep = PE(end);

% Standard plots to be exported by FVconvdiff2D_print_plot
solverPlotSelection = 1:7;              % contour + centerlines

% Keep standard solver diagnostics silent
doSolverDiagnostics = false;

% Close figures after export in batch mode
closeSolverFigs = true;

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
nSchemes = size(FVSCHEME,1);
nPe      = numel(PE);
nN       = numel(N);

% DFwest(ip, in, is):
%   ip = Peclet-number index
%   in = mesh-size index
%   is = scheme index
DFwest = zeros(nPe, nN, nSchemes);

% CDS warning bookkeeping
% The preprocess function may warn when the cell Peclet number exceeds the
% CDS stability guideline. To avoid warning spam, warnings are suppressed
% during assembly and only a compact summary is printed here.
cdsHasPcellIssue = false;
cdsPcellMax      = -inf;
cdsPcellCount    = 0;

% TT snapshots for selected Peclet numbers
% TTsnap{k,is} stores the reconstructed field TT corresponding to:
%   k  = selected Peclet-number index in PeSel
%   is = scheme index
TTsnap = cell(numel(PeSel), nSchemes);

%% Main loop over schemes, grids, and Peclet numbers
% For each FV scheme, each mesh size, and each Peclet number:
%   1) assemble the linear system,
%   2) solve it directly,
%   3) post-process the west-wall diffusive flux,
%   4) optionally store TT snapshots and standard plots.

for is = 1:nSchemes
    fvscheme = strtrim(lower(FVSCHEME(is,:)));

    for in = 1:nN
        n  = N(in);
        dx = L / n;

        for ip = 1:nPe
            Pe = PE(ip);

            % Assemble the finite volume system
            if strcmpi(fvscheme,'cds')
                Pcell = Pe * dx;

                if Pcell >= 2
                    cdsHasPcellIssue = true;
                    cdsPcellMax      = max(cdsPcellMax, Pcell);
                    cdsPcellCount    = cdsPcellCount + 1;
                end

                ws = warning;
                warning('off','all');
                [A,s] = FVconvdiff2D_preprocess(n, L, Pe, problem, fvscheme);
                warning(ws);
            else
                [A,s] = FVconvdiff2D_preprocess(n, L, Pe, problem, fvscheme);
            end

            % Direct solution of the linear system
            Tvec = A \ s(:);
            T    = reshape(Tvec, [n n]);

            % Post-processing
            [TT, ~, CF, DF] = FVconvdiff2D_postprocess(T, n, L, Pe, problem, fvscheme);
            DFwest(ip, in, is) = DF(1);

            % Store TT snapshots at selected Peclet numbers
            if doTT_3Pe && (n == nTT)
                k = find(PeSel == Pe, 1);
                if ~isempty(k)
                    TTsnap{k,is} = TT;
                end
            end

            % Optional standard solver plots for all cases
            if saveSolverPlotsAllCases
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
                    'closeAfterSave', closeSolverFigs);

                FVconvdiff2D_print_plot( ...
                    T, TT, A, s, solve_time, iter, relres, ...
                    n, L, Pe, problem, fvscheme, 'direct', resHist, ...
                    CF, DF, 0, opts);
            end

             % Optional standard solver plots for one representative case
             if saveSolverPlotsRepresentative && (n == nPlotRep) && (Pe == PePlotRep)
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
                    'closeAfterSave', closeSolverFigs);

                FVconvdiff2D_print_plot( ...
                    T, TT, A, s, solve_time, iter, relres, ...
                    n, L, Pe, problem, fvscheme, 'direct', resHist, ...
                    CF, DF, 0, opts);
            end

        end
    end
end

%% Print
if doPrintProblem
    fprintf('\n=========================== PROBLEM 2b SUMMARY ===========================\n');
    fprintf('Corner flow (problem = 2), L = %.6g\n', L);
    fprintf('Boundary conditions:\n');
    fprintf('  West  wall: Dirichlet, T = 0\n');
    fprintf('  East  wall: Dirichlet, T = 1\n');
    fprintf('  South wall: Dirichlet, T = x\n');
    fprintf('  North wall: Neumann,   dT/dy = 0\n\n');

    fprintf('Sweep parameters:\n');
    fprintf('  N  = [%s]\n', num2str(N));
    fprintf('  Pe = [%g ... %g] with %d values\n', PE(1), PE(end), numel(PE));
    fprintf('  Schemes: %s, %s\n', ...
        upper(strtrim(FVSCHEME(1,:))), upper(strtrim(FVSCHEME(2,:))));

    % Compact CDS caution summary
    if any(strcmpi(strtrim(cellstr(FVSCHEME)),'cds')) && cdsHasPcellIssue
        fprintf('\n[CDS caution] Cell Peclet number Pcell = Pe*(L/n) exceeded 2 in %d cases.\n', cdsPcellCount);
        fprintf('              Maximum observed Pcell = %.3g\n', cdsPcellMax);
        fprintf('              CDS may show oscillatory behavior in convection-dominated regimes.\n');
    end

    % Pcell range for each mesh size
    fprintf('\nCell Peclet-number ranges Pcell = Pe*(L/n):\n');
    for in = 1:nN
        n = N(in);
        Pmin = PE(1)   * (L/n);
        Pmax = PE(end) * (L/n);
        fprintf('  n = %4d : Pcell in [%.3g ... %.3g]\n', n, Pmin, Pmax);
    end

    % High-Pe saturation check using the last two Peclet numbers
    if nPe >= 2
        ipPrev = nPe - 1;
        ipLast = nPe;

        fprintf('\nHigh-Pe saturation check based on the last two Peclet values: |DFwest(Pe_end) - DFwest(Pe_prev)|\n');

        for is = 1:nSchemes
            sch = upper(strtrim(FVSCHEME(is,:)));
            for in = 1:nN
                d = abs(DFwest(ipLast,in,is) - DFwest(ipPrev,in,is));
                fprintf('  %s, n = %d : %.3e\n', sch, N(in), d);
            end
        end
    end

    % Table of DFwest values for each scheme
    for is = 1:nSchemes
        sch = upper(strtrim(FVSCHEME(is,:)));

        fprintf('\n--- Scheme: %s ---\n', sch);
        fprintf('%10s', 'Pe');
        for in = 1:nN
            fprintf('%18s', sprintf('DFwest (n=%d)', N(in)));
        end
        fprintf('\n');

        for ip = 1:nPe
            fprintf('%10g', PE(ip));
            for in = 1:nN
                fprintf('%18.6e', DFwest(ip,in,is));
            end
            fprintf('\n');
        end
    end

    fprintf('==========================================================================\n');
end

%% Plots
% (1) DFwest versus Peclet
% left  : CDS results for all mesh sizes
% right : UDS results for all mesh sizes

figure(301); clf
set(gcf,'Color','w');
set(gcf,'InvertHardcopy','off');

tl = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');

for is = 1:nSchemes
    ax = nexttile;
    hold(ax,'on');

    sch = upper(strtrim(FVSCHEME(is,:)));
    h = gobjects(nN,1);

    for in = 1:nN
        h(in) = semilogx(ax, PE, DFwest(:,in,is), 'LineWidth', 1.4);
    end

    xlabel(ax,'Pe');
    ylabel(ax,'DF_{west}');
    title(ax, sprintf('%s: DF_{west} versus Pe', sch));

    leg = arrayfun(@(nn) sprintf('n = %d', nn), N, 'UniformOutput', false);
    legend(ax, h, leg, 'Location', 'northeast');
end

if savePlots
    PlotToFileColorPDF(gcf, fullfile(outRoot, 'Fig301_DFwest_vs_Pe.pdf'), 22, 12);
end

% (2) TT fields at selected Peclet numbers
% Reconstructed temperature fields are shown for three representative Peclet
% numbers (low, mid, high) at the finest selected grid.

if doTT_3Pe
    dx = L / nTT;
    xc = dx/2 : dx : (L - dx/2);
    xt = [0 xc L];
    [Xt,Yt] = meshgrid(xt, xt);      
    levels = linspace(0, 1, nLevels);

    for k = 1:numel(PeSel)
        Pe = PeSel(k);

        figure(310+k); clf
        set(gcf,'Color','w');
        set(gcf,'InvertHardcopy','off');

        tl = tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
        
        for is = 1:nSchemes
            ax = nexttile;
            hold(ax,'on');

            sch = upper(strtrim(FVSCHEME(is,:)));
            TT  = TTsnap{k,is};

            if isempty(TT)
                text(ax, 0.1, 0.5, '(snapshot missing)', 'Units', 'normalized');
                axis(ax,'off');
                continue;
            end

            contourf(ax, Xt, Yt, TT, levels, 'LineColor', 'none');
            axis(ax,'equal');
            axis(ax,'tight');
            caxis(ax,[0 1]);

            cb = colorbar(ax);
            cb.Label.String = 'T';

            xlabel(ax,'x');
            ylabel(ax,'y');
            title(ax, sprintf('%s: TT field (n=%d, Pe=%g)', sch, nTT, Pe));
        end

        if savePlots
            PlotToFileColorPDF(gcf, ...
                fullfile(outRoot, sprintf('Fig%03d_TT_full_Pe_%g.pdf', 310+k, Pe)), ...
                22, 12);
        end
    end
end