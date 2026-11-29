function out = FVconvdiff2D_print_plot( ...
    T, TT, A, s, solve_time, iter, relres, ...
    n, L, Pe, problem, fvscheme, linsolver, resHist, CF, DF, GHC, opts)
%% *****************************************************************************
% FVconvdiff2D_print_plot
%   Print diagnostic information and generate the standard set of plots for
%   the steady two-dimensional convection-diffusion finite volume solution.
%
%   The function can also optionally export the generated figures to PDF
%   files inside a user-defined output folder.
%
%   Input:
%     T              : Temperature field at cell centers, size n-by-n
%     TT             : Temperature field extended to the walls,
%                      size (n+2)-by-(n+2)
%     A              : Sparse system matrix, size (n^2)-by-(n^2)
%     s              : Source array including BC contributions, size n-by-n
%     solve_time     : CPU time required to solve the linear system
%     iter           : Number of iterations performed by the solver
%     relres         : Final relative residual reported by the solver
%     n              : Number of cells along each spatial direction
%     L              : Side length of the square domain
%     Pe             : Global Peclet number
%     problem        : Problem identifier, either 1 or 2
%     fvscheme       : Convection discretization, either 'cds' or 'uds'
%     linsolver      : Linear solver identifier
%     resHist        : Residual history for iterative solvers
%     CF             : Net convective wall fluxes [W E S N]
%     DF             : Net diffusive wall fluxes  [W E S N]
%     GHC            : Global heat conservation residual
%     opts           : Optional structure controlling printing, plotting,
%                      and saving options
%
%   Options in opts:
%     opts.doPrint        : If true, print diagnostic information
%                           (default: true)
%     opts.plots          : Vector of plot IDs to generate, chosen among 1:8
%                           (default: 1:8)
%     opts.savePlots      : If true, export plots to PDF
%                           (default: false)
%     opts.figSizeCm      : Figure size in centimeters for PDF export
%                           (default: [16 12])
%     opts.closeAfterSave : If true, close each figure after saving
%                           (default: false)
%     opts.outputFolder   : Name of subfolder inside ../output/ where PDF
%                           files are saved
%                           (default: 'figures_solver_fv2d')
%
%   Output:
%     out.caseDir         : Folder where PDFs were saved
%                           (empty if saving is disabled)
%     out.files           : Cell array containing full paths of saved files
%
%   Notes:
%   - Plot numbering is fixed as follows:
%       1 : Extended temperature field, surface top view
%       2 : Extended temperature field, filled contour
%       3 : Velocity field at cell centers
%       4 : Centerline temperature profiles
%       5 : Convective and diffusive wall flux comparison
%       6 : Residual history for iterative solvers
%       7 : Computed vs exact 1D solution (problem 1 only)
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Input checks
if nargin < 18 || isempty(opts)
    opts = struct();
end

if ~isfield(opts, 'doPrint')
    opts.doPrint = true;
end

if ~isfield(opts, 'plots')
    opts.plots = 1:8;
end

if ~isfield(opts, 'savePlots')
    opts.savePlots = false;
end

if ~isfield(opts, 'figSizeCm')
    opts.figSizeCm = [16 12];
end

if ~isfield(opts, 'closeAfterSave')
    opts.closeAfterSave = false;
end

if ~isfield(opts, 'outputFolder') || isempty(opts.outputFolder)
    opts.outputFolder = 'figures_solver_fv2d';
end

% Validate essential scalar inputs.
validateattributes(n, {'numeric'}, {'scalar','integer','>=',2}, ...
    mfilename, 'n');

validateattributes(L, {'numeric'}, {'scalar','real','finite','>',0}, ...
    mfilename, 'L');

assert(ischar(fvscheme) || isstring(fvscheme), ...
    'fvscheme must be a character array or string.');

assert(ischar(linsolver) || isstring(linsolver), ...
    'linsolver must be a character array or string.');

fvscheme  = lower(string(fvscheme));
linsolver = lower(string(linsolver));

% Ensure that the selected plot IDs are unique and restricted to the valid
% range from 1 to 8.
opts.plots = unique(opts.plots(:).');
opts.plots = opts.plots(opts.plots >= 1 & opts.plots <= 8);

% Initialize output structure.
out.caseDir = '';
out.files   = {};

% Helper for deciding whether a given plot must be generated.
doPlot = @(id) ismember(id, opts.plots);

%% DIAGNOSTICS
% Print a structured summary of the preprocessing, linear solve, and
% post-processing results.
Nunk = n^2;
b = s(:);

if opts.doPrint
    fprintf('\n==================== DIAGNOSTICS: PRE / SOLVE / POST ====================\n');
    fprintf('Case: problem=%d, scheme=%s, n=%d, Pe=%.6g, L=%.6g, dx=%.6g\n', ...
        problem, char(fvscheme), n, Pe, L, L/n);

    % (1) Pre-processing diagnostics
    fprintf('\n[PRE] Linear system assembly\n');
    fprintf('  Number of unknowns: N = n^2 = %d\n', Nunk);
    fprintf('  Matrix size        : %d x %d\n', size(A,1), size(A,2));
    fprintf('  Number of nonzeros : %d\n', nnz(A));
    fprintf('  Matrix density     : %.3e\n', nnz(A) / Nunk^2);

    dA = full(diag(A));
    fprintf('  Diagonal range     : min = %.6g, max = %.6g\n', min(dA), max(dA));

    rowSum = full(sum(A,2));
    fprintf('  Row sum range      : min = %.6g, max = %.6g\n', min(rowSum), max(rowSum));

    % (2) Linear-solver diagnostics
    fprintf('\n[SOLVE] Linear solve quality\n');
    r = b - A*T(:);
    relRes2   = norm(r,2)   / max(norm(b,2),   eps);
    relResInf = norm(r,inf) / max(norm(b,inf), eps);

    fprintf('  Relative residual in 2-norm   : %.3e\n', relRes2);
    fprintf('  Relative residual in inf-norm : %.3e\n', relResInf);
    fprintf('  Solver used                   : %s\n', char(linsolver));
    fprintf('  Solve time [s]                : %.6e\n', solve_time);
    fprintf('  Iterations                    : %d\n', iter);
    fprintf('  Reported relative residual    : %.3e\n', relres);

    if ~isempty(resHist)
        fprintf('  Residual history              : first = %.3e, last = %.3e\n', ...
            resHist(1), resHist(end));
    end

    % (3) Solution check
    fprintf('\n[SANITY] Solution plausibility\n');
    fprintf('  Minimum temperature           : %.6g\n', min(T(:)));
    fprintf('  Maximum temperature           : %.6g\n', max(T(:)));

    % (4) Post-processing diagnostics
    fprintf('\n[POST] Fluxes and conservation\n');
    fprintf('  CF [W E S N] = [% .6e  % .6e  % .6e  % .6e]\n', CF);
    fprintf('  DF [W E S N] = [% .6e  % .6e  % .6e  % .6e]\n', DF);
    fprintf('  GHC          = % .6e\n', GHC);

    fluxScale = max([abs(CF(:)); abs(DF(:)); 0]);
    GHCn = abs(GHC) / max(fluxScale, eps);
    fprintf('  Normalized GHC                : %.3e\n', GHCn);
    fprintf('==========================================================================\n');
end

%% PLOTTING SETUP
% (0.1) Mesh / coordinate arrays
dx = L / n;
xc = dx/2 : dx : (L - dx/2);
xt = [0, xc, L];

[Xc, Yc] = meshgrid(xc);
[Xt, Yt] = meshgrid(xt);

% (0.2) Velocity field at cell centers
if problem == 1
    Uc = ones(n,n);
    Vc = zeros(n,n);

elseif problem == 2
    Uc = -Xc;
    Vc =  Yc;

else
    error('Selected problem is not implemented.');
end

% (0.3) Case title and filename-friendly case label
titleString = sprintf('Problem %d, FV-%s, n=%d, Pe=%.6g', ...
    problem, char(fvscheme), n, Pe);

PeStr = num2str(Pe, '%.6g');
PeStr = strrep(PeStr, '.', 'p');
PeStr = strrep(PeStr, '-', 'm');

caseName = sprintf('problem_%d_n_%d_Pe_%s_%s_%s', ...
    problem, n, PeStr, char(fvscheme), char(linsolver));

%% OUTPUT FOLDER AND PDF SETUP
hasPDFprinter = false;

if opts.savePlots
    thisFile = mfilename('fullpath');
    thisDir  = fileparts(thisFile);

    commonDir = fullfile(thisDir, '..', '..', 'common_functions');
    figRoot   = fullfile(thisDir, '..', 'output', char(opts.outputFolder));
    caseDir   = fullfile(figRoot, caseName);

    if exist(commonDir, 'dir') == 7
        addpath(commonDir);
    else
        warning('common_functions folder not found at: %s', commonDir);
    end

    if exist(figRoot, 'dir') ~= 7
        mkdir(figRoot);
    end

    if exist(caseDir, 'dir') ~= 7
        mkdir(caseDir);
    end

    out.caseDir = caseDir;

    hasPDFprinter = (exist('PlotToFileColorPDF', 'file') == 2);
    if ~hasPDFprinter
        warning('PlotToFileColorPDF.m not found on MATLAB path. Using print -dpdf fallback.');
    end
end

%Local helper for figure export
    function saveCurrentFig(figId, shortName)
        if ~opts.savePlots
            return;
        end

        xcm = opts.figSizeCm(1);
        ycm = opts.figSizeCm(2);

        fileName = fullfile(out.caseDir, sprintf('Fig%02d_%s.pdf', figId, shortName));

        if hasPDFprinter
            PlotToFileColorPDF(gcf, fileName, xcm, ycm);
        else
            set(gcf, 'PaperUnits', 'centimeters');
            set(gcf, 'PaperSize', [xcm, ycm]);
            set(gcf, 'PaperPositionMode', 'manual');
            set(gcf, 'PaperPosition', [0, 0, xcm, ycm]);
            print('-dpdf', fileName);
        end

        out.files{end+1,1} = fileName; 

        if opts.closeAfterSave
            close(gcf);
        end
    end

%% PLOTS
% (1) Extended temperature field: surface top view
if doPlot(1)
    figure(1); clf
    surf(Xt, Yt, TT, 'EdgeColor', 'none');
    view(0,90);
    axis equal tight
    xlabel('x');
    ylabel('y');
    title([titleString, ' | TT (surface top view)']);
    cb = colorbar;
    cb.Label.String = 'T';

    saveCurrentFig(1, 'TT_surf');
end

% (2) Extended temperature field: filled contour
if doPlot(2)
    figure(2); clf
    contourf(Xt, Yt, TT, 20, 'LineColor', 'none');
    axis equal tight
    xlabel('x');
    ylabel('y');
    title([titleString, ' | TT (filled contour)']);
    cb = colorbar;
    cb.Label.String = 'T';

    saveCurrentFig(2, 'TT_contour');
end

% (3) Velocity field at cell centers
if doPlot(3)
    figure(3); clf
    quiver(Xc, Yc, Uc, Vc);
    axis equal tight
    xlabel('x');
    ylabel('y');
    title([titleString, ' | Velocity field at cell centers']);

    saveCurrentFig(3, 'Velocity_quiver');
end


% (4) Midline temperature profiles
if doPlot(4)
    iMid = ceil(n/2);
    jMid = ceil(n/2);

    figure(4); clf
    ax = gca;
    hold(ax, 'on');

    h1 = plot(ax, xc, T(jMid,:), 'o-', 'LineWidth', 1.5);
    h2 = plot(ax, xc, T(:,iMid), 's-', 'LineWidth', 1.5);

    xlabel(ax, 'coordinate');
    ylabel(ax, 'T');
    title(ax, [titleString, ' | Midline temperature  profiles']);

    legend(ax, [h1 h2], ...
        {sprintf('Horizontal midline, j = %d', jMid), ...
       sprintf('Vertical midline, i = %d', iMid)}, ...
        'Location', 'northwest');

    saveCurrentFig(4, 'Midline_temperature_profiles');
end

% (5) Convective and diffusive wall fluxes
if doPlot(5)
    wallNames = {'W','E','S','N'};

    figure(5); clf
    ax = gca;

    bh = bar(ax, [CF(:), DF(:)]);
    set(ax, 'XTickLabel', wallNames);
    xlabel(ax, 'Wall');
    ylabel(ax, 'Flux');
    title(ax, [titleString, ' | Wall flux components']);

    legend(ax, bh, {'CF (convective)', 'DF (diffusive)'}, ...
        'Location', 'northeast');

    text(ax, 0.02, 0.95, sprintf('GHC = %.3e', GHC), ...
        'Units', 'normalized', 'FontSize', 10);

    saveCurrentFig(5, 'Wall_fluxes');
end

% (6) Residual history for iterative solvers
if doPlot(6)
    if ~isempty(resHist) && linsolver ~= "direct"
        figure(6); clf
        ax = gca;

        semilogy(ax, 1:numel(resHist), resHist, 'LineWidth', 1.5);
        xlabel(ax, 'Iteration');
        ylabel(ax, 'Relative residual');
        title(ax, [titleString, ' | Iterative solver convergence']);

        saveCurrentFig(6, 'Residual_history');
    end
end

% (7) Computed vs exact 1D solution for problem 1
if doPlot(7) && (problem == 1)
    iMid = ceil(n/2); 
    jMid = ceil(n/2);

    xExact = linspace(0, L, 400);
    TExact = (exp(Pe * xExact) - 1) ./ (exp(Pe * L) - 1);

    Tcomp = T(jMid,:);
    Tex_c = (exp(Pe * xc) - 1) ./ (exp(Pe * L) - 1);
    errL2 = norm(Tcomp(:) - Tex_c(:), 2) / max(norm(Tex_c(:), 2), eps);

    figure(7); clf
    ax = gca;
    hold(ax, 'on');

    h1 = plot(ax, xc,     Tcomp,  'o-', 'LineWidth', 1.5);
    h2 = plot(ax, xExact, TExact, '--', 'LineWidth', 1.5);

    xlabel(ax, 'x');
    ylabel(ax, 'T');
    title(ax, sprintf('%s | Computed vs exact (relative L2 error = %.3e)', ...
        titleString, errL2));

    legend(ax, [h1 h2], {'Computed solution', 'Exact 1D solution'}, ...
        'Location', 'northwest');

    saveCurrentFig(7, 'Computed_vs_Exact');
end

end
