%% *****************************************************************************
% E221_FD_EvenGrid:
%   Convergence study for finite-difference approximations of the first
%   derivative of a periodic test function on a uniform (evenly spaced) grid.
%
%   The script:
%     1) Samples f(x) = sin(kx) on a periodic grid x in [0, L) with N points.
%     2) Approximates f'(x) using several FD stencils defined by (a,b), where
%        the stencil covers indices i-a : i+b (total a+b+1 points).
%     3) Computes the maximum absolute error on INTERIOR points only
%        (boundaries are excluded because non-periodic stencils are used).
%     4) Fits convergence rates both versus dx and versus N using log-log
%        least-squares fits.
%     5) Produces diagnostic plots:
%          - max error vs dx (with fitted trend lines)
%          - max error vs N  (with fitted trend lines)
%          - local slopes between refinements
%          - derivative profile comparison on the finest grid
%
% Input (set below in the "Input" section):
%   L       : domain length
%   N       : vector of grid sizes (refinement levels)
%   STENCIL : [a b] pairs, one per scheme
%
% Output:
%   - Printed summary of errors and fitted orders
%   - PDF plots saved in ./plot
%
% Notes:
%   - The function is periodic, but the FD operator is applied only on interior
%     indices i = 1+a ... N-b (no wrapping). This avoids implementing periodic
%     indexing and isolates "interior truncation error".
%   - Coefficients are obtained from fdcoeff_1d_evengrid(a,b), where A(2,:)
%     corresponds to (df/dx)*dx. Hence the final derivative is divided by dx.
%
% Author   : Giulio La Sala
% Version  : final (21/03/2026)
%*******************************************************************************

%% Housekeeping
clc; close all; clear;

%% Paths (keep the project structure portable)
baseDir = fileparts(mfilename('fullpath'));
addpath(fullfile(baseDir,'..','..','common_functions'));

plotDir = fullfile(baseDir,'plot');
if ~exist(plotDir,'dir')
    mkdir(plotDir);
end

%% Input
L       = 1;                                   % domain length
N       = [5 10 20 40 80 160 320];             % number of grid points (refinement sequence)
STENCIL = [ 0 1 ;  1 1 ;  2 2 ];               % [a b] pairs: stencil uses points i-a ... i+b

%% Test function definition (smooth, periodic benchmark)
k     = 2*pi/L;                                % wavenumber → sin(2*pi*x/L) has period L
fun   = @(x) sin(k*x);                         % f(x)
dfun  = @(x) k*cos(k*x);                       % exact derivative f'(x)

% For each N, the grid is x_j = j*dx, j=0..N-1, on [0, L)
Dx    = L./N;                                  % dx for each refinement level

%% Preallocation and bookkeeping
ns    = size(STENCIL,1);                       % number of FD schemes
nN    = length(N);                             % number of refinements

ERROR = zeros(ns,nN);                          % max error per scheme and per N

% Convergence fit arrays: ERROR ~ C*dx^p and ERROR ~ C*N^{-p}
ROCdx  = zeros(ns,1);                          % fitted p vs dx
Cfitdx = zeros(ns,1);                          % fitted C vs dx
TLdx   = zeros(ns,nN);                         % trend-line values vs dx

ROCN   = zeros(ns,1);                          % fitted p vs N
CfitN  = zeros(ns,1);                          % fitted C vs N
TLN    = zeros(ns,nN);                         % trend-line values vs N

% Expected formal orders for the chosen stencils (for reference in prints)
expectedOrder = [1; 2; 4];                     % (0,1) forward → 1st, (1,1) central -> 2nd, (2,2) central -> 4th

% Store one derivative profile on the finest grid for visualization
storeN = N(end);                               % pick finest grid size

%% Compute FD approximations and max errors
for s = 1:ns
    % Stencil parameters:
    %   a = number of points to the LEFT
    %   b = number of points to the RIGHT
    a = STENCIL(s,1);
    b = STENCIL(s,2);

    % Build FD coefficient matrix for a uniform grid stencil [-a..b].
    % Convention used by fdcoeff_1d_evengrid:
    %   A(2,:) are the coefficients that approximate (df/dx)*dx.
    A = fdcoeff_1d_evengrid(a,b);
    c = A(2,:);                                % row vector, length (a+b+1)

    for n = 1:nN
        dx = Dx(n);

        % Periodic sampling grid on [0, L) with N points
        x = (0:N(n)-1)' * dx;

        % Evaluate exact function and derivative
        f_exact  = fun(x);
        df_exact = dfun(x);

        % FD derivative array:
        % initialize as NaN so that boundary points are clearly excluded
        df_fd = nan(size(x));

        % Interior index range where the full stencil is available without wrapping:
        % i = 1+a ... N-b  
        I = (1+a):(N(n)-b);

        % Apply the stencil at each interior point:
        % df(i) ≈ (1/dx) * sum_{j=-a..b} c_j * f(i+j)
        % where c_j correspond to offsets [-a..b] in order.
        for ii = I
            % Extract local stencil values f(ii-a : ii+b)
            f_stencil = f_exact(ii-a:ii+b);    % column vector length (a+b+1)

            % Dot product with coefficients → approximates (df/dx)*dx, hence /dx
            df_fd(ii) = (c * f_stencil) / dx;
        end

        % Max error on interior points only
        ERROR(s,n) = max(abs(df_fd(I) - df_exact(I)));

        % Save one representative derivative profile on the finest grid
        if N(n) == storeN && s == 2
            x_fine      = x;
            df_exact_f  = df_exact;
            df_fd_f     = df_fd;
            I_fine      = I;
        end
    end
end

%% Fit convergence rates:
% 1) versus dx: ERROR ~ C*dx^p  →  log(ERROR) = p*log(dx) + log(C)
% 2) versus N : ERROR ~ C*N^{-p} → log(ERROR) = -p*log(N) + log(C)
for s = 1:ns
    % Fit vs dx
    p_dx      = polyfit(log(Dx), log(ERROR(s,:)), 1);
    ROCdx(s)  = p_dx(1);                       % slope = p
    Cfitdx(s) = exp(p_dx(2));                  % intercept = log(C)
    TLdx(s,:) = Cfitdx(s) * (Dx.^ROCdx(s));    % fitted curve for plotting

    % Fit vs N
    p_N       = polyfit(log(N),  log(ERROR(s,:)), 1);
    ROCN(s)   = -p_N(1);                       % slope is negative → p = -slope
    CfitN(s)  = exp(p_N(2));
    TLN(s,:)  = CfitN(s) * (N.^(-ROCN(s)));
end

%% Print summary to command window
fprintf('\n================ Convergence Study Summary ================\n');
fprintf('Function: f(x)=sin(kx),  k=2*pi/L,  L=%.3g\n', L);
fprintf('Error norm: max |df_FD - df_exact| on INTERIOR points only\n\n');
fprintf('-----------------------------------------------------------\n\n');

for s = 1:ns
    a = STENCIL(s,1); b = STENCIL(s,2);

    fprintf('Scheme %d: stencil (a=%d, b=%d)\n', s, a, b);
    fprintf('  Expected order (formal): %d\n', expectedOrder(s));
    fprintf('  Fitted order (vs dx):             %.4f   (ERROR ~ C*dx^p)\n', ROCdx(s));
    fprintf('  Fitted constant C (vs dx):        %.4e\n', Cfitdx(s));
    fprintf('  Fitted order (vs N):              %.4f   (ERROR ~ C*N^{-p})\n', ROCN(s));
    fprintf('  Fitted constant C (vs N):         %.4e\n', CfitN(s));

    header = sprintf('\n    %6s  %12s  %12s\n', 'N', 'dx', 'ERROR');
    fprintf(header);
    fprintf('    %s\n', repmat('-',1,length(header)-1));
    for n = 1:nN
        fprintf('    %6d  %12.4e  %12.4e\n', N(n), Dx(n), ERROR(s,n));
    end
    fprintf('\n-----------------------------------------------------------\n\n');
end

%% Plots (saved as PDF in plotDir)
% Figure 1: Error vs dx (left) and Error vs N (right)
fig1 = figure(1); clf(fig1);
set(fig1,'Color','w');

tiledlayout(1,2,'TileSpacing','compact','Padding','compact');

% ---------------------- (a) Max error vs dx ----------------------
nexttile(1);

h1 = loglog(Dx, ERROR(1,:), 'o-', 'LineWidth', 1.5); hold on;
h2 = loglog(Dx, ERROR(2,:), 's-', 'LineWidth', 1.5);
h3 = loglog(Dx, ERROR(3,:), 'd-', 'LineWidth', 1.5);

% Trend lines from fitted model
loglog(Dx, TLdx(1,:), '--', 'LineWidth', 1.5, 'HandleVisibility','off');
loglog(Dx, TLdx(2,:), '--', 'LineWidth', 1.5, 'HandleVisibility','off');
loglog(Dx, TLdx(3,:), '--', 'LineWidth', 1.5, 'HandleVisibility','off');

box('on');
xlabel('dx');
ylabel('max |df_{FD} - df_{exact}| (interior points)');
title('Error vs dx');

leg1 = sprintf('Forward (a=0,b=1)');
leg2 = sprintf('Central (a=1,b=1)');
leg3 = sprintf('5-pt centered (a=2,b=2)');
legend([h1 h2 h3], leg1, leg2, leg3, 'Location', 'southeast');

% ---------------------- (b) Max error vs N ----------------------
nexttile(2);

g1 = loglog(N, ERROR(1,:), 'o-', 'LineWidth', 1.5); hold on;
g2 = loglog(N, ERROR(2,:), 's-', 'LineWidth', 1.5);
g3 = loglog(N, ERROR(3,:), 'd-', 'LineWidth', 1.5);

% Trend lines from fitted model
loglog(N, TLN(1,:), '--', 'LineWidth', 1.5, 'HandleVisibility','off');
loglog(N, TLN(2,:), '--', 'LineWidth', 1.5, 'HandleVisibility','off');
loglog(N, TLN(3,:), '--', 'LineWidth', 1.5, 'HandleVisibility','off');

box('on');
xlabel('N');
ylabel('max |df_{FD} - df_{exact}| (interior points)');
title('Error vs N');

leg1N = sprintf('Forward (a=0,b=1)');
leg2N = sprintf('Central (a=1,b=1)');
leg3N = sprintf('5-pt centered (a=2,b=2)');
legend([g1 g2 g3], leg1N, leg2N, leg3N, 'Location', 'southwest');

filename_1 = fullfile(plotDir,'E221_01_Error_vs_dx_and_N');
PlotToFileColorPDF(gcf, filename_1, 16, 10);

% Figure 2: Local slope between successive refinements (vs dx)
% p_local = log(E_{n+1}/E_n) / log(dx_{n+1}/dx_n)
fig2 = figure(2); clf(fig2); 
ax = gca;
hold on;
set(fig2,'Color','w');

pLocal = zeros(ns, nN-1);
h = gobjects(ns,1);   % array di handle grafici

for s = 1:ns
    for n = 1:(nN-1)
        pLocal(s,n) = log(ERROR(s,n+1)/ERROR(s,n)) / log(Dx(n+1)/Dx(n));
    end

    % salva l'handle della curva
    h(s) = semilogx(Dx(2:end), pLocal(s,:), 'o-', 'LineWidth', 1.5);
end

box('on');
xlabel(ax, 'dx (coarser \Rightarrow finer)');
ylabel(ax, 'local slope p_{local}');
title(ax, 'Local convergence slopes between refinements');

legend(ax, h, {'Forward (0,1)','Central (1,1)','5-pt (2,2)'}, ...
       'Location','northwest');

filename_2 = fullfile(plotDir,'E221_02_Local_Slopes_dx');
PlotToFileColorPDF(gcf, filename_2, 16, 10);

% Figure 3: Derivative comparison on the finest grid (central scheme shown)
fig3 = figure(3); clf(fig3);
set(fig3,'Color','w');

ax = gca;

h1 = plot(ax, x_fine, df_exact_f, 'LineWidth', 1.5); hold on;
h2 = plot(ax, x_fine(I_fine), df_fd_f(I_fine), '--', 'LineWidth', 1.5);

box('on');
xlabel(ax, 'x');
ylabel(ax, 'df/dx');
title(ax, sprintf('Derivative on finest grid N=%d (central scheme a=1,b=1)', storeN));

legend(ax, [h1 h2], {'Exact df/dx','FD df/dx (interior only)'}, ...
        'Location', 'southeast');

filename_3 = fullfile(plotDir,'E221_03_Derivative_FinestGrid');
PlotToFileColorPDF(gcf, filename_3, 16, 10);
