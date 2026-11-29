%% *****************************************************************************
% E223_FD2D_StructuredGrid: 
%   2D finite-difference approximation of the mixed derivative f_xy = ∂²f/∂x∂y
%   for the smooth periodic test function
%       f(x,y) = sin(k1 x) sin(k2 y)
%   on the rectangular domain:
%       0 <= x <= L1,   0 <= y <= L2
%   using a 2nd-order centered scheme (3-point stencil in each direction).
%
%   Discretization idea:
%     - Build 1D first-derivative matrices Dx1D and Dy1D on uniform grids.
%     - Form the 2D mixed-derivative operator for vectorized fields F(:).
%       With MATLAB's column-major ordering (F(:) stacks columns), the operator
%       corresponding to "apply Dy in y and Dx in x" is:
%           Dxy2D = kron(Dy1D, Dx1D)
%       This is equivalent to (Dx2D * Dy2D) where:
%           Dx2D = kron(Iy, Dx1D)   acts along x (within each column)
%           Dy2D = kron(Dy1D, Ix)   acts along y (between rows)
%       and Dx2D*Dy2D = kron(Dy1D, Dx1D).
%
%   Convergence study:
%     - Compute max absolute error of f_xy on the whole domain (all points)
%       and on interior points only (where centered stencils are used in both
%       x and y).
%     - Verify the expected 2nd-order behavior by log-log error vs grid spacing h.
%
% Outputs:
%   - Printed table of errors and observed local slopes.
%   - Plots: error vs h (log-log), local slopes, and an optional error map.
%
% Notes:
%   - Grids include endpoints (linspace), so dx = L1/(N-1), dy = L2/(N-1).
%   - Interior index set is I = 1+a : N-b with a=b=1 for 3-point centered stencils.
%
% Author   : Giulio La Sala
% Version  : final (21/03/2026)
%*******************************************************************************

%% Clear
clc; close all; clear;

%% Directory 
baseDir = fileparts(mfilename('fullpath'));

part1Dir = fileparts(baseDir);

addpath(genpath(part1Dir));

plotDir = fullfile(baseDir,'plot');
if ~exist(plotDir,'dir')
    mkdir(plotDir);
end

%% Input
Nvec  = [20 40 80 160 320];     % number of grid points in x and y (Nx=Ny)
Nplot = 80;                     % representative grid for the error map
L1    = 1;                      % domain length in x
L2    = 1;                      % domain length in y

% 3-point centered stencils in x and y => a=b=1
a     = 1;
b     = 1;
DERx  = 1;                       % first derivative in x
DERy  = 1;                       % first derivative in y

%% Initialize analytic functions
k1   = 2*pi/L1;
k2   = 2*pi/L2;

f    = @(x,y) sin(k1*x).*sin(k2*y);
fxy  = @(x,y) (k1*k2)*cos(k1*x).*cos(k2*y);   % exact mixed derivative ∂²f/∂x∂y

h       = zeros(size(Nvec));      % characteristic spacing (here h = max(dx,dy))
err_all = zeros(size(Nvec));      % max error over all grid points
err_int = zeros(size(Nvec));      % max error over interior points only

%% Loop over grid refinements
for iN = 1:numel(Nvec)
    N = Nvec(iN);

    % Uniform grids including endpoints
    x  = linspace(0, L1, N).';
    y  = linspace(0, L2, N).';

    dx = x(2)-x(1);
    dy = y(2)-y(1);

    % For Nx=Ny store a single representative spacing
    h(iN) = max(dx,dy);

    % Grid arrays (size N-by-N)
    [X,Y] = meshgrid(x,y);

    % Field and exact mixed derivative on the grid
    F_exact   = f(X,Y);
    Fxy_exact = fxy(X,Y);

    % 1D differentiation matrices (uniform grid)
    Dx1D = diffmatrix_1d_uniform(DERx, N, dx, a, b);
    Dy1D = diffmatrix_1d_uniform(DERy, N, dy, a, b);

    % 2D mixed derivative operator for MATLAB vectorization F(:)
    Dxy2D = kron(Dy1D, Dx1D);

    % Apply operator to the vectorized field and reshape back to N-by-N
    fvec      = F_exact(:);
    fxy_num_v = Dxy2D * fvec;
    fxy_num   = reshape(fxy_num_v, N, N);

    % Absolute error field
    E = abs(fxy_num - Fxy_exact);

    % Store one representative error map for plotting
    if N == Nplot
        x_plot = x;
        y_plot = y;
        E_plot = E;
    end

    % Max error on whole domain (all points)
    err_all(iN) = max(E(:));

    % Max error on interior only (centered stencils valid in both directions)
    I = (1+a):(N-b);
    err_int(iN) = max(E(I,I), [], 'all');
end

%% Local convergence rates between successive refinements
rate_int = nan(size(Nvec));
rate_all = nan(size(Nvec));

for i = 1:numel(Nvec)-1
    rate_int(i) = log(err_int(i)/err_int(i+1)) / log(h(i)/h(i+1));
    rate_all(i) = log(err_all(i)/err_all(i+1)) / log(h(i)/h(i+1));
end

%% Print
header = sprintf('\n    %2s  %10s  %18s  %18s  %12s\n', 'N','h','max err (all)','max err (int)','rate(int)');
fprintf('%s', header);
fprintf('%s\n', repmat('-',1,length(header)+1));
for i = 1:numel(Nvec)
    fprintf('%5d   %10.3e   %16.6e   %18.6e   %10.3f\n', ...
        Nvec(i), h(i), err_all(i), err_int(i), rate_int(i));
end
fprintf('%s\n\n', repmat('-',1,length(header)+1));

%% Plot
% Figure 1: Convergence on log-log scale vs h
fig1 = figure(1); clf(fig1);
set(fig1,'Color','w');
ax = axes(fig1);
hold(ax,'on');

h1 = loglog(ax, h, err_int, 'o-',  'LineWidth', 1.5);
h2 = loglog(ax, h, err_all, 's--', 'LineWidth', 1.5);

% Reference O(h^2) line
p = 2;
Cref = err_int(1) / (h(1)^p);
loglog(ax, h, Cref*h.^p, ':', 'LineWidth', 1.5, 'HandleVisibility', 'off');

set(ax, 'XScale', 'log', 'YScale', 'log');

box(ax,'on');
xlabel(ax, 'Grid spacing h');
ylabel(ax, 'max |f_{xy}^{FD} - f_{xy}^{exact}|');
title(ax, 'Convergence of mixed derivative f_{xy}');

% Report a representative observed order
pInt = rate_int(end-1);
pAll = rate_all(end-1);

leg1 = sprintf('Interior error (p\\approx %.2f)', pInt);
leg2 = sprintf('All-points error (p\\approx %.2f)', pAll);

legend(ax, [h1 h2], {leg1, leg2}, 'Location', 'southeast');

filename_1 = fullfile(plotDir,'E223_01_Error_vs_h');
PlotToFileColorPDF(gcf, filename_1, 16, 10);

% Figure 2: Local slopes vs h (plot against the finer h value)
fig2 = figure(2); clf(fig2);
ax = gca;
set(fig2,'Color','w');

h1 = semilogx(ax , h(2:end), rate_int(1:end-1), 'o-','LineWidth',1.5); hold on;

box('on');
xlabel(ax, 'h (coarser \rightarrow finer)');
ylabel(ax,'local slope p_{local}');
title(ax,'Local convergence slopes (interior)');

% Reference line p=2
yline(2, ':', 'LineWidth', 1.5, 'HandleVisibility','off');

legend(ax, h1, {'p_{local} from interior error'}, 'Location','southwest');

filename_2 = fullfile(plotDir,'E223_02_LocalSlopes_Interior');
PlotToFileColorPDF(gcf, filename_2, 16, 10);


% Figure 3: Error map on one representative grid
% This plot often shows larger errors near boundaries, since boundary rows may
% not use the same centered stencil as the interior.
if exist('E_plot','var') && exist('x_plot','var') && exist('y_plot','var')
    fig3 = figure(3); clf(fig3);
    set(fig3,'Color','w');

    imagesc(x_plot, y_plot, E_plot);
    axis xy; colorbar;
    box('on');
    xlabel('x'); ylabel('y');
    title(sprintf('Absolute error map |f_{xy}^{FD}-f_{xy}^{exact}| (N=%d)', numel(x_plot)));

    filename_3 = fullfile(plotDir,'E223_03_ErrorMap');
    PlotToFileColorPDF(gcf, filename_3, 16, 10);
end
