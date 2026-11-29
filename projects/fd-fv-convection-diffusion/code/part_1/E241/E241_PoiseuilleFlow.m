%% *****************************************************************************
% E241_PoiseuilleFlow:
%   Finite-difference solution of the 1D Poiseuille flow model problem on [0,1]
%   using second-order central differences, and a convergence/error study for
%   increasing grid resolution N.
%
%   Governing equation (non-dimensional, as in the course notes):
%     d^2u/dz^2 = -8,           z ∈ (0,1)
%     u(0) = 0,  u(1) = 0       (no-slip Dirichlet boundary conditions)
%
%   Exact solution (from the notes):
%     u_exact(z) = 4 z (1 - z)
%
%   Discretization:
%     - Grid with Nk+1 points: z_i = i*dz,  i=0..Nk,  dz=1/Nk
%     - Interior second derivative approximated by central differences:
%         (u_{i-1} - 2u_i + u_{i+1})/dz^2 = -8
%       Multiply by dz^2:
%         u_{i-1} - 2u_i + u_{i+1} = -8 dz^2
%     - Boundary conditions imposed by replacing first and last rows by
%       identity rows so that u_0=0 and u_N=0 are enforced exactly.
%
%   Study output:
%     - Maximum error max|u_FD - u_exact| (here computed on ALL grid points)
%     - Log-log least squares fits of ERROR vs dz and ERROR vs N:
%         ERROR ~ C*dz^p   and   ERROR ~ C*N^{-p}
%     - Plots saved to ./plot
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
% N contains the number of sub-intervals (so there are N+1 grid points).
N = round(logspace(log10(3),log10(1000),25));

%% Preallocate storage
ERROR = zeros(1, length(N));    % max error for each N
Dx    = zeros(1, length(N));    % dz for each N (here dz = 1/N)

%% Solve Poiseuille model problem for each grid resolution
for k = 1:length(N)

    Nk = N(k);
    dz = 1/Nk;                  % dz = 1/N from the notes
    Dx(k) = dz;

    % Grid: Nk+1 points on [0,1]
    z = linspace(0,1,Nk+1)';     % column vector, z_0=0 ... z_N=1

    % System size
    n = Nk + 1;                  % unknowns u_0 ... u_N
    e = ones(n,1);

    % Build sparse second-derivative operator (scaled form without /dz^2):
    A = spdiags([e -2*e e], -1:1, n, n);

    % Impose Dirichlet boundary conditions u(0)=0 and u(1)=0:
    % Replace first and last rows by identity rows.
    A(1,:)     = 0;  A(1,1)     = 1;
    A(end,:)   = 0;  A(end,end) = 1;

    % Right-hand side vector
    b = zeros(n,1);
    b(2:end-1) = -8 * dz^2;      % interior forcing after multiplying by dz^2
    b(1)       = 0;              % boundary values
    b(end)     = 0;

    % Solve the linear system
    u = A \ b;

    % Exact solution on the same grid
    u_exact = 4*z.*(1 - z);

    % Max error in infinity norm (computed on all grid points)
    ERROR(k) = max(abs(u - u_exact));
end

%% Convergence rate fits
% Fit ERROR ~ C * dz^p  → log(ERROR) = p log(dz) + log(C)
p_dz   = polyfit(log(Dx), log(ERROR), 1);
ROC_dz = p_dz(1);
C_dz   = exp(p_dz(2));
TL_dz  = C_dz * (Dx.^ROC_dz);

% Fit ERROR ~ C * N^{-p} → log(ERROR) = -p log(N) + log(C)
p_N   = polyfit(log(N), log(ERROR), 1);
ROC_N = -p_N(1);
C_N   = exp(p_N(2));
TL_N  = C_N * (N.^(-ROC_N));

%% Console output 
fprintf('\n==================== Poiseuille FD error study ====================\n');
fprintf('Model     : u''''(z) = -8 on [0,1], u(0)=u(1)=0, exact u=4z(1-z)\n');
fprintf('Fit vs dz : ERROR ~ C * dz^p   → p = %.4f, C = %.4e\n', ROC_dz, C_dz);
fprintf('Fit vs N  : ERROR ~ C * N^{-p} → p = %.4f, C = %.4e\n', ROC_N,  C_N);
fprintf('-------------------------------------------------------------------\n');

% Show a few representative values (coarse / mid / fine)
idxShow = unique([1, round(numel(N)/2), numel(N)]);

header = sprintf('\n    %1s  %10s  %13s\n', 'N','dz','max error');
fprintf(header);
fprintf('--------------------------------\n');
for j = 1:numel(idxShow)
    kk = idxShow(j);
    fprintf('%5d   %9.3e   %12.6e\n', N(kk), Dx(kk), ERROR(kk));
end
fprintf('\n');


%% Plots
fig = figure(1); clf(fig);
set(fig,'Color','w');

tl = tiledlayout(fig,1,2,'TileSpacing','compact','Padding','compact');

% Subplot 1: Error vs dz
ax1 = nexttile(tl,1);
hold(ax1,'on');

h1 = loglog(ax1, Dx, ERROR, 'o-', 'LineWidth', 1.5);
loglog(ax1, Dx, TL_dz, '--', 'LineWidth', 1.5, 'HandleVisibility','off');

set(ax1,'XScale','log','YScale','log');
box(ax1,'on');

xlabel(ax1,'\Deltaz');
ylabel(ax1,'max |u_{FD} - u_{exact}|');
title(ax1,sprintf('Error vs \\Deltaz  (fitted p = %.3f)', ROC_dz));

legend(ax1, h1, {'FD error'}, 'Location','southwest');

% Subplot 2: Error vs N
ax2 = nexttile(tl,2);
hold(ax2,'on');

h2 = loglog(ax2, N, ERROR, 's-', 'LineWidth', 1.5);
loglog(ax2, N, TL_N, '--', 'LineWidth', 1.5, 'HandleVisibility','off');

set(ax2,'XScale','log','YScale','log');
box(ax2,'on');

xlabel(ax2,'N');
ylabel(ax2,'max |u_{FD} - u_{exact}|');
title(ax2,sprintf('Error vs N  (fitted p = %.3f)', ROC_N));

legend(ax2, h2, {'FD error'}, 'Location','southwest');

% Save
filename = fullfile(plotDir,'E241_Error_vs_dz_and_N');
PlotToFileColorPDF(gcf, filename, 16, 7.5);
