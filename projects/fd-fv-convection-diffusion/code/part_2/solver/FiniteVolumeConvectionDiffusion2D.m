%% *****************************************************************************
% File: FiniteVolumeConvectionDiffusion2D.m
%   Script for simulation of a steady two-dimensional convection-diffusion
%   heat problem on a square domain using a cell-centered Finite Volume Method
%   on a Cartesian, structured mesh with square control volumes.
%
%   Central differencing is used for the diffusive fluxes. Convective fluxes
%   are discretized either by central differencing (CDS) or by upwind
%   differencing (UDS).
%
%   No volumetric source terms are included. The implementation is limited to
%   the following two velocity fields and boundary-condition configurations:
%
%     1) Uniform flow:
%           [u,v] = [1,0]
%        Boundary conditions:
%           West  wall: Dirichlet, T = 0
%           East  wall: Dirichlet, T = 1
%           South wall: Neumann,   dT/dy = 0
%           North wall: Neumann,   dT/dy = 0
%
%     2) Corner flow:
%           [u,v] = [-x,y]
%        Boundary conditions:
%           West  wall: Dirichlet, T = 0
%           East  wall: Dirichlet, T = 1
%           South wall: Dirichlet, T = x
%           North wall: Neumann,   dT/dy = 0
%
%   The resulting linear system is solved either directly using Matlab's
%   backslash operator or iteratively using Jacobi, Gauss-Seidel, or SOR.
%
% Input         :
%   n           : Number of cells along each spatial direction
%   L           : Size of square domain in x- and y-direction
%   Pe          : Global Peclet number
%   problem     : Problem identifier, either 1 or 2
%   scheme      : Convection discretization, either 'cds' or 'uds'
%   solver      : Linear solver, either 'direct', 'jacobi', 'gs', or 'sor'
%   tol         : Relative residual tolerance for iterative solvers
%   maxIter     : Maximum number of iterations for iterative solvers
%   omega       : Relaxation factor for SOR
%
% Output        :
%   T           : Temperature at cell centers, T(1:n,1:n)
%   A           : Linear system matrix, A(1:n^2,1:n^2)
%   s           : Source array including boundary contributions, s(1:n,1:n)
%   TT          : Temperature field extended to the walls, TT(1:n+2,1:n+2)
%   CF, DF      : Convective and diffusive wall fluxes, [W E S N]
%   GHC         : Global heat conservation residual
%   solve_time  : CPU time for solution of A*T(:) = s(:)
%   Diagnostic output and plots
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Housekeeping 
clear; close all; clc;

%% Inputs
n       = 5;
L       = 1.0;
Pe      = 7.0;
problem = 1;
scheme  = 'uds';

% Linear solver parameters
% solver   : 'direct' | 'jacobi' | 'gs' | 'sor'
% tol      : stopping criterion based on relative residual
% maxIter  : maximum number of iterations for stationary iterative methods
% omega    : relaxation factor used only by SOR
% storeRes : logical flag to store residual history
solver   = 'direct';
tol      = 1e-10;
maxIter  = 20000;
omega    = 1.5;
storeRes = true;

% Benchmark comparison settings
runBenchmark = false;  % set true when the course benchmark files are in data/benchmark
benchmarkDir = fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'benchmark');

%% Input checks
assert(n >= 2 && mod(n,1) == 0, 'n must be an integer greater than or equal to 2.');
assert(L > 0, 'L must be strictly positive.');
assert(Pe >= 0, 'Pe must be non-negative.');
assert(problem == 1 || problem == 2, 'problem must be either 1 or 2.');
assert(strcmpi(scheme,'cds') || strcmpi(scheme,'uds'), ...
    'scheme must be either ''cds'' or ''uds''.');
assert(ismember(lower(solver), {'direct','jacobi','gs','sor'}), ...
    'solver must be ''direct'', ''jacobi'', ''gs'', or ''sor''.');

%% PRE-PROCESSING
% Build the linear system associated with the finite volume discretization:
%   A * T(:) = s(:)
% where:
%   - A contains the algebraic coefficients of the discretized transport
%     equation for all control volumes,
%   - T(:) is the vector of unknown temperatures at cell centers,
%   - s(:) contains the boundary-condition contributions.

%% (1) Mesh / coordinate arrays
% The domain is discretized with a structured Cartesian mesh made of square
% control volumes. Cell centers are located halfway between adjacent faces.
dx = L / n;
dy = dx;                           
faceArea = dx;                     

xf = 0:dx:L;                       % x-coordinates of cell faces
yf = 0:dy:L;                       % y-coordinates of cell faces
xc = dx/2 : dx : (L - dx/2);       % x-coordinates of cell centers

%% (2) Convective velocity field at faces (arrays of size n-by-n)
% The velocity components are evaluated at the west/east and south/north
% faces of each control volume. The resulting arrays have size n-by-n so
% that each entry corresponds to one control volume and one specific face.
if problem == 1
    % Problem 1: uniform flow [u,v] = [1,0]
    Uw = ones(n,n);                % u-velocity at west faces
    Ue = ones(n,n);                % u-velocity at east faces
    Vs = zeros(n,n);               % v-velocity at south faces
    Vn = zeros(n,n);               % v-velocity at north faces

elseif problem == 2
    % Problem 2: corner flow [u,v] = [-x,y]
    % West and east face velocities depend on x-face coordinates.
    Uw = repmat(-xf(1:n),    n, 1);
    Ue = repmat(-xf(2:n+1),  n, 1);

    % South and north face velocities depend on y-face coordinates.
    Vs = repmat( yf(1:n)'  , 1, n);
    Vn = repmat( yf(2:n+1)', 1, n);

else
    error('Selected problem is not implemented.');
end

%% (3) Convective face fluxes (non-dimensional)
% The non-dimensional convective flux through each face is:
%   F = Pe * (normal velocity component) * (face area)

Fw = Pe .* Uw .* faceArea;         % Convective flux through west faces
Fe = Pe .* Ue .* faceArea;         % Convective flux through east faces
Fs = Pe .* Vs .* faceArea;         % Convective flux through south faces
Fn = Pe .* Vn .* faceArea;         % Convective flux through north faces

%% (4) Diffusive coefficients
% For a uniform Cartesian mesh with square cells:
%   Dw = De = -dy/dx = -1
%   Ds = Dn = -dx/dy = -1
% With square cells, dy = dx, hence all diffusive coefficients are equal to -1.
Dw = -ones(n,n);
De = -ones(n,n);
Ds = -ones(n,n);
Dn = -ones(n,n);

%% (5) Finite volume coefficients for interior control volumes
% Compute the algebraic coefficients aW, aE, aS, aN, and aP according to
% the selected convection scheme.
switch lower(scheme)

    case 'cds'
        % Central differencing for convection.
        % Each neighbor coefficient combines a diffusive contribution and a
        % centered approximation of the convective contribution.
        aW = Dw - 0.5 * Fw;
        aE = De + 0.5 * Fe;
        aS = Ds - 0.5 * Fs;
        aN = Dn + 0.5 * Fn;

        % The diagonal coefficient is obtained by collecting all neighbor
        % contributions and the net convective outflow term.
        aP = -(aW + aE + aS + aN) + (Fe - Fw + Fn - Fs);

        % For CDS, oscillatory solutions may occur for sufficiently large
        % cell Peclet number. This warning is purely informative.
        cellPe = Pe * dx;
        if cellPe >= 2
            warning('CDS may produce oscillations because cell Peclet number Pe*dx = %.6g >= 2.', cellPe);
        end

    case 'uds'
        % Upwind differencing for convection.
        % The selected expressions enforce the correct upwind bias depending
        % on the local sign of the convective flux at each face.
        aW = Dw - max(Fw,0);
        aE = De - max(-Fe,0);
        aS = Ds - max(Fs,0);
        aN = Dn - max(-Fn,0);

        % Diagonal coefficient obtained consistently with the discrete balance.
        aP = -(aW + aE + aS + aN) + (Fe - Fw + Fn - Fs);

    otherwise
        error('Unknown convection scheme. Use ''cds'' or ''uds''.');
end

%% (6) Boundary conditions and source array
% Prescribed Dirichlet values at west and east walls
Tw = 0.0;
Te = 1.0;

% Indices of boundary-adjacent control volumes
iWest  = 1;
iEast  = n;
jSouth = 1;
jNorth = n;

% Initialize source array
s = zeros(n,n);

% --- West wall: Dirichlet condition T = Tw
% Ghost value is eliminated so the boundary contribution is moved into the
% diagonal coefficient and source term.
aP(:,iWest) = aP(:,iWest) - aW(:,iWest);
s(:,iWest)  = s(:,iWest)  - 2.0 * aW(:,iWest) * Tw;
aW(:,iWest) = 0.0;

% --- East wall: Dirichlet condition T = Te
aP(:,iEast) = aP(:,iEast) - aE(:,iEast);
s(:,iEast)  = s(:,iEast)  - 2.0 * aE(:,iEast) * Te;
aE(:,iEast) = 0.0;

if problem == 1
    % --- South wall: homogeneous Neumann condition dT/dy = 0
    % Zero normal gradient implies zero diffusive contribution through the
    % south boundary, which is enforced by eliminating aS.
    aP(jSouth,:) = aP(jSouth,:) + aS(jSouth,:);
    aS(jSouth,:) = 0.0;

    % --- North wall: homogeneous Neumann condition dT/dy = 0
    aP(jNorth,:) = aP(jNorth,:) + aN(jNorth,:);
    aN(jNorth,:) = 0.0;

elseif problem == 2
    % --- South wall: Dirichlet condition T = x
    % The prescribed boundary value varies along the wall and is evaluated
    % at the x-coordinates corresponding to cell-center projections.
    Ts = xc;                       
    aP(jSouth,:) = aP(jSouth,:) - aS(jSouth,:);
    s(jSouth,:)  = s(jSouth,:)  - 2.0 * aS(jSouth,:) .* Ts;
    aS(jSouth,:) = 0.0;

    % --- North wall: homogeneous Neumann condition dT/dy = 0
    aP(jNorth,:) = aP(jNorth,:) + aN(jNorth,:);
    aN(jNorth,:) = 0.0;
end

%% (7) Assembly of sparse matrix A
% The 2D unknown field T is vectorized using Matlab column-major ordering:
%   k = j + (i-1)*n
% where:
%   - i is the index in x-direction,
%   - j is the index in y-direction.
%
% The sparse matrix is assembled using its five non-zero diagonals:
%   west   → offset -n
%   south  → offset -1
%   center → offset  0
%   north  → offset +1
%   east   → offset +n

N = n^2;                           % Total number of unknowns

% Convert coefficient arrays into column vectors
aWv = aW(:);
aEv = aE(:);
aSv = aS(:);
aNv = aN(:);
aPv = aP(:);

% Remove artificial wrap-around couplings between consecutive columns in the
% vectorized system.
firstInColumn = 1:n:N;
lastInColumn  = n:n:N;
aSv(firstInColumn) = 0.0;
aNv(lastInColumn)  = 0.0;

% Build the five diagonals required by spdiags.
diagW = [aWv(n+1:end); zeros(n,1)];
diagS = [aSv(2:end); 0];
diagP =  aPv;
diagN = [0; aNv(1:end-1)];
diagE = [zeros(n,1); aEv(1:end-n)];

% Assemble sparse system matrix
A = spdiags([diagW, diagS, diagP, diagN, diagE], [-n, -1, 0, 1, n], N, N);

%% LINEAR SOLVER
% Solve the linear algebraic system: A * Tvec = b
% where b is the vectorized source array s(:).

%% (1) Right-hand side and initialization
b = s(:);                          % Vectorized right-hand side
Tvec = zeros(N,1);                 % Initial solution vector
solve_time = NaN;                  % CPU time placeholder
iter = 0;                          % Iteration counter
relres = NaN;                      % Final relative residual
resHist = [];                      % Residual history

% Basic consistency checks before solving
assert(issparse(A) && all(size(A) == [N N]), ...
    'A must be a sparse matrix of size n^2-by-n^2.');
assert(numel(b) == N, ...
    'The right-hand side vector b must have length n^2.');

%% (2) Solution of the linear system
% Solve either directly or with a stationary iterative method.
tstart = tic;

switch lower(solver)

    case 'direct'
        % Matlab backslash operator: robust direct solve for sparse systems.
        Tvec = A \ b;

        % Compute residual after solution.
        r = b - A*Tvec;
        relres = norm(r,2) / max(norm(b,2), eps);
        iter = 0;

        if storeRes
            resHist = relres;
        end

    case {'jacobi','gs','sor'}
        % Initial guess for iterative solvers.
        x = zeros(N,1);

        % Split A into diagonal, strict lower, and strict upper parts:
        %   A = D + L + U
        Dmat = spdiags(diag(A), 0, N, N);
        Lmat = tril(A,-1);
        Umat = triu(A, 1);

        switch lower(solver)
            case 'jacobi'
                invM = @(rhs) (Dmat \ rhs);

            case 'gs'
                invM = @(rhs) ((Dmat + Lmat) \ rhs);

            case 'sor'
                invM = @(rhs) ((Dmat + omega*Lmat) \ rhs);
        end

        % Use ||b|| as normalization factor for the relative residual.
        bnorm = max(norm(b,2), eps);

        for k = 1:maxIter

            switch lower(solver)
                case 'jacobi'
                    % Jacobi update:
                    % x^(k+1) = D^{-1} [b - (L+U)x^(k)]
                    xnew = invM(b - (Lmat + Umat)*x);

                case 'gs'
                    % Gauss-Seidel update:
                    % (D+L)x^(k+1) = b - Ux^(k)
                    xnew = invM(b - Umat*x);

                case 'sor'
                    % Successive Over-Relaxation update.
                    rhs = omega*b - (omega*Umat + (omega-1)*Dmat)*x;
                    xnew = invM(rhs);
            end

            % Compute relative residual of the new iterate.
            r = b - A*xnew;
            relres = norm(r,2) / bnorm;

            if storeRes
                resHist(k,1) = relres;
            end

            % Update iterate and iteration counter.
            x = xnew;
            iter = k;

            % Stop when the required tolerance is achieved.
            if relres < tol
                break
            end
        end

        Tvec = x;

    otherwise
        error('Unknown solver. Use ''direct'', ''jacobi'', ''gs'', or ''sor''.');
end

solve_time = toc(tstart);

%% (3) Reshape vector solution into 2D temperature field
T = reshape(Tvec, [n,n]);

%% POST-PROCESSING
% Extend the temperature field to the domain boundaries and compute wall
% fluxes and global heat conservation.

%% (1) Mesh / coordinate arrays
dx = L / n;
dy = dx;
xf = 0:dx:L;
yf = 0:dy:L;
xc = dx/2 : dx : (L - dx/2);
yc = dy/2 : dy : (L - dy/2);

%% (2) Convective velocity field at faces (arrays of size n-by-n)
if problem == 1
    Uw = ones(n,n);
    Ue = ones(n,n);
    Vs = zeros(n,n);
    Vn = zeros(n,n);

elseif problem == 2
    Uw = repmat(-xf(1:n),    n, 1);
    Ue = repmat(-xf(2:n+1),  n, 1);
    Vs = repmat( yf(1:n)'  , 1, n);
    Vn = repmat( yf(2:n+1)', 1, n);

else
    error('Selected problem is not implemented.');
end

%% (3) Temperature field extended to the walls
TT = zeros(n+2, n+2);
TT(2:n+1, 2:n+1) = T;

if strcmpi(scheme,'cds')
    % ----- CDS -----
    % West/East Dirichlet imposed strongly in post-processing
    TT(2:n+1, 1)   = 0.0;   % West: T = 0
    TT(2:n+1, n+2) = 1.0;   % East: T = 1

    if problem == 1
        % South/North homogeneous Neumann
        TT(1,   2:n+1) = T(1,:);
        TT(n+2, 2:n+1) = T(n,:);

    elseif problem == 2
        % South Dirichlet: T = x
        TT(1,   2:n+1) = xc;
        % North homogeneous Neumann
        TT(n+2, 2:n+1) = T(n,:);
    end

elseif strcmpi(scheme,'uds')
    % ----- UDS -----
    % Dirichlet walls must use the numerical boundary temperatures
    % defined by the scheme (weak imposition).
    % West: Tw = 2*Ta - T1, with Ta = 0  -> Tw = -T(:,1)
    TT(2:n+1, 1)   = -T(:,1);

    % East: Te = Tn  (downstream UDS boundary)
    TT(2:n+1, n+2) = T(:,n);

    if problem == 1
        % South/North homogeneous Neumann
        TT(1,   2:n+1) = T(1,:);
        TT(n+2, 2:n+1) = T(n,:);

    elseif problem == 2
        % South wall has Dirichlet T = x.
        % Since v=0 on y=0, the convective south flux is zero anyway.
        % For the reconstructed field, keep the physical boundary value.
        TT(1,   2:n+1) = xc;

        % North homogeneous Neumann
        TT(n+2, 2:n+1) = T(n,:);
    end

else
    error('Unknown scheme.');
end

% Corner values
TT(1,1)       = TT(2,1);
TT(1,n+2)     = TT(2,n+2);
TT(n+2,1)     = TT(n+1,1);
TT(n+2,n+2)   = TT(n+1,n+2);

%% (4) Wall temperature gradients
% Use the numerical diffusive boundary gradients consistent with the
% first-order Dirichlet ghost-point closure.

Ta_w = zeros(n,1);      % West boundary value T=0
Tb_e = ones(n,1);       % East boundary value T=1

% West / East
dTdx_w = 2*(T(:,1) - Ta_w)/dx;
dTdx_e = 2*(Tb_e  - T(:,n))/dx;

% South / North
if problem == 1
    % South and North are homogeneous Neumann
    dTdy_s = zeros(n,1);
    dTdy_n = zeros(n,1);

elseif problem == 2
    % South Dirichlet: T = x
    Ts = xc(:);
    dTdy_s = 2*(T(1,:)' - Ts)/dy;

    % North homogeneous Neumann
    dTdy_n = zeros(n,1);
end

%% (5) Wall convective velocities
% Evaluate velocity components on the physical domain boundaries. These are
% needed to compute the convective contribution to the wall fluxes.
if problem == 1
    u_w = ones(n,1);
    u_e = ones(n,1);
    v_s = zeros(n,1);
    v_n = zeros(n,1);

elseif problem == 2
    u_w = zeros(n,1);
    u_e = -L * ones(n,1);
    v_s = zeros(n,1);
    v_n =  L * ones(n,1);
end

%% (6) Face temperatures used in convective wall fluxes
% Use the numerical boundary temperatures defined by the scheme.

if strcmpi(scheme,'uds')
    % UDS boundary face temperatures from the FV boundary-flux definitions.

    % West boundary: Dirichlet weakly imposed
    % Tw = 2*Ta - T1, with Ta = 0
    Tface_w = -T(:,1);

    % East boundary
    if problem == 1
        % Problem 1: the flow exits the domain at the east boundary (u > 0).
        Tface_e = T(:,n);
    
    elseif problem == 2
        % Problem 2: the velocity field u = -x gives u < 0 at the east wall
        Tface_e = 2*Te - T(:,n);
    end

    if problem == 1
        % South/North are insulating and v = 0 anyway
        Tface_s = T(1,:)';
        Tface_n = T(n,:)';

    elseif problem == 2
        % South: v = 0 on y = 0, so CFs = 0 regardless of Tface_s
        Tface_s = xc(:);

        % North: outflow with homogeneous Neumann
        Tface_n = T(n,:)';
    end

elseif strcmpi(scheme,'cds')
    % CDS uses the wall values stored in TT
    Tface_w = TT(2:n+1, 1);
    Tface_e = TT(2:n+1, n+2);
    Tface_s = TT(1,     2:n+1)';
    Tface_n = TT(n+2,   2:n+1)';

else
    error('Unknown scheme.');
end

%% (7) Wall fluxes and global heat conservation
% Convective wall flux: CF = integral( Pe * (n·u) * T dS )
%
% Diffusive wall flux:  DF = integral( n·grad(T) dS )
%
% The sign convention is based on the outward normal vector on each wall.

% Convective fluxes
CFw = Pe * sum((-u_w) .* Tface_w) * dx;     % West wall, outward normal  = (-1,0)
CFe = Pe * sum(( u_e) .* Tface_e) * dx;     % East wall, outward normal  = (+1,0)
CFs = Pe * sum((-v_s) .* Tface_s) * dx;     % South wall, outward normal = (0,-1)
CFn = Pe * sum(( v_n) .* Tface_n) * dx;     % North wall, outward normal = (0,+1)

% Diffusive fluxes
DFw = sum(-dTdx_w) * dx;
DFe = sum( dTdx_e) * dx;
DFs = sum(-dTdy_s) * dx;
DFn = sum( dTdy_n) * dx;

CF  = [CFw, CFe, CFs, CFn];
DF  = [DFw, DFe, DFs, DFn];

% Global heat conservation residual
GHC = sum(CF) - sum(DF);

%% DIAGNOSTICS
fprintf('\n============================== DIAGNOSTICS: PRE / SOLVE / POST ==============================\n');
fprintf('Case: problem=%d, scheme=%s, n=%d, Pe=%.6g, L=%.6g, dx=%.6g\n', ...
    problem, scheme, n, Pe, L, dx);

% (1) System information
fprintf('\n[PRE] Linear system assembly\n');
fprintf('  - Number of unknowns: N = n^2 = %d\n', N);
fprintf('  - Matrix size        : %d x %d\n', size(A,1), size(A,2));
fprintf('  - Number of nonzeros : %d\n', nnz(A));
fprintf('  - Matrix density     : %.3e\n', nnz(A) / N^2);

dA = full(diag(A));
fprintf('  - Diagonal range     : min = %.6g, max = %.6g\n', min(dA), max(dA));

rowSum = full(sum(A,2));
fprintf('  - Row sum range      : min = %.6g, max = %.6g\n', min(rowSum), max(rowSum));

% (2) Solver quality
fprintf('\n[SOLVE] Linear solve quality\n');
r = b - A*T(:);
relRes2   = norm(r,2)   / max(norm(b,2),   eps);
relResInf = norm(r,inf) / max(norm(b,inf), eps);

fprintf('  - Relative residual in 2-norm   : %.3e\n', relRes2);
fprintf('  - Relative residual in inf-norm : %.3e\n', relResInf);
fprintf('  - Solver used                   : %s\n', solver);
fprintf('  - Solve time [s]                : %.6e\n', solve_time);
fprintf('  - Iterations                    : %d\n', iter);
fprintf('  - Reported relative residual    : %.3e\n', relres);

if ~isempty(resHist)
    fprintf('  - Residual history              : first = %.3e, last = %.3e\n', ...
        resHist(1), resHist(end));
end

% (3) Solution plausibility
fprintf('\n[SANITY] Solution plausibility\n');
fprintf('  - Minimum temperature           : %.6g\n', min(T(:)));
fprintf('  - Maximum temperature           : %.6g\n', max(T(:)));

% (4) Flux balance
fprintf('\n[POST] Fluxes and conservation\n');
fprintf('  - CF [W E S N] = [% .6e  % .6e  % .6e  % .6e]\n', CF);
fprintf('  - DF [W E S N] = [% .6e  % .6e  % .6e  % .6e]\n', DF);
fprintf('  - GHC          = % .6e\n', GHC);

fluxScale = max([abs(CF(:)); abs(DF(:)); 0]);
GHCn = abs(GHC) / max(fluxScale, eps);
fprintf('  Normalized GHC: %.3e\n', GHCn);
fprintf('===============================================================================================\n');

%% PLOTTING
% (0) Coordinate arrays for visualization
xt = [0, xc, L];
yt = [0, yc, L];
[Xc, Yc] = meshgrid(xc, yc);
[Xt, Yt] = meshgrid(xt, yt);

titleString = sprintf('Problem %d, FV-%s, n=%d, Pe=%.3g', problem, scheme, n, Pe);

% (1) Extended temperature field: surface view
figure(1); clf
surf(Xt, Yt, TT, 'EdgeColor', 'none');
view(0,90);
axis equal tight
xlabel('x');
ylabel('y');
title([titleString, ' | TT (surface top view)']);
cb = colorbar;
cb.Label.String = 'T';

% (2) Extended temperature field: filled contour
figure(2); clf
contourf(Xt, Yt, TT, 20, 'LineColor', 'none');
axis equal tight
xlabel('x');
ylabel('y');
title([titleString, ' | TT (filled contour)']);
cb = colorbar;
cb.Label.String = 'T';

% (3) Velocity field at cell centers
% For visualization, velocities are reconstructed at cell centers.
if problem == 1
    Uc = ones(n,n);
    Vc = zeros(n,n);
else
    [Xcc, Ycc] = meshgrid(xc, yc);
    Uc = -Xcc;
    Vc =  Ycc;
end

figure(3); clf
quiver(Xc, Yc, Uc, Vc);
axis equal tight
xlabel('x');
ylabel('y');
title([titleString, ' | Velocity field at cell centers']);
grid on

% (4) Midline temperature profiles
iMid = ceil(n/2);
jMid = ceil(n/2);

figure(4); clf
plot(xc, T(jMid,:), 'o-', 'LineWidth', 1.5); hold on
plot(yc, T(:,iMid), 's-', 'LineWidth', 1.5);
xlabel('Coordinate');
ylabel('T');
legend(sprintf('Horizontal midline, j = %d', jMid), ...
       sprintf('Vertical midline, i = %d', iMid), ...
       'Location', 'northwest');
title([titleString, ' | Midline temperature profiles']);
grid on

% (5) Convective and diffusive wall fluxes
wallLabels = {'W','E','S','N'};

figure(5); clf
bar([CF(:), DF(:)]);
set(gca, 'XTickLabel', wallLabels);
xlabel('Wall');
ylabel('Flux');
legend('Convective flux', 'Diffusive flux', 'Location', 'best');
title([titleString, ' | Wall flux contributions']);
grid on
text(0.02, 0.95, sprintf('GHC = %.3e', GHC), 'Units', 'normalized', 'FontSize', 10);

% (6) Residual history for iterative solvers
if ~isempty(resHist) && any(strcmpi(solver, {'jacobi','gs','sor'}))
    figure(6); clf
    semilogy(1:numel(resHist), resHist, 'LineWidth', 1.5);
    xlabel('Iteration');
    ylabel('Relative residual');
    title([titleString, ' | Iterative solver convergence']);
    grid on
end

% (7) Comparison with exact 1D solution for problem 1
if problem == 1
    xExact = linspace(0, L, 400);
    TExact = (exp(Pe * xExact) - 1) ./ (exp(Pe * L) - 1);

    Tnum = T(jMid,:);
    Texc = (exp(Pe * xc) - 1) ./ (exp(Pe * L) - 1);
    errL2 = norm(Tnum(:) - Texc(:), 2) / max(norm(Texc(:), 2), eps);

    figure(7); clf
    plot(xc, Tnum, 'o-', 'LineWidth', 1.5); hold on
    plot(xExact, TExact, '--', 'LineWidth', 1.5);
    xlabel('x');
    ylabel('T');
    legend('Computed solution', 'Exact 1D solution', 'Location', 'best');
    title(sprintf('%s | Computed vs exact (relative L2 error = %.3e)', titleString, errL2));
    grid on
end

%% BENCHMARK COMPARISON
% Compare the current results against a stored benchmark file, if available.
if runBenchmark
    fprintf('\n============================== BENCHMARK TEST ==============================\n');
    

    benchmarkName = sprintf('Benchmark_n%d_Pe%d_problem%d_FV%s-cds.mat', ...
        n, round(Pe), problem, scheme);
    benchmarkFile = fullfile(benchmarkDir, benchmarkName);

    if ~exist(benchmarkFile, 'file')
        fprintf('Benchmark file not found.\n');
        fprintf('  Expected file: %s\n', benchmarkFile);
        fprintf('  Check the selected values of n, Pe, problem, and scheme.\n');
        fprintf('=====================================================================\n');
    else
        fprintf('Loading benchmark file:\n  %s\n', benchmarkFile);
        B = load(benchmarkFile);

        relErrFro = @(X,Y) norm(X - Y, 'fro') / max(norm(Y, 'fro'), eps);
        relErr2   = @(x,y) norm(x - y, 2)     / max(norm(y, 2), eps);

        if isfield(B,'A')
            fprintf('\n[A]  Relative Frobenius error = %.3e\n', relErrFro(A, B.A));
        else
            fprintf('\n[A]  Matrix A not found in benchmark file.\n');
        end

        if isfield(B,'s')
            fprintf('[s]  Relative L2 error        = %.3e\n', relErr2(s(:), B.s(:)));
        else
            fprintf('[s]  Source array s not found in benchmark file.\n');
        end

        if isfield(B,'T')
            fprintf('[T]  Relative L2 error        = %.3e\n', relErr2(T(:), B.T(:)));
        else
            fprintf('[T]  Temperature field T not found in benchmark file.\n');
        end

        if isfield(B,'TT')
            fprintf('[TT] Relative L2 error        = %.3e\n', relErr2(TT(:), B.TT(:)));
        else
            fprintf('[TT] Extended field TT not found in benchmark file.\n');
        end

        if isfield(B,'CF')
            fprintf('\n[CF] Current = [% .6e % .6e % .6e % .6e]\n', CF);
            fprintf('[CF] Bench   = [% .6e % .6e % .6e % .6e]\n', B.CF);
            fprintf('[CF] Relative L2 error = %.3e\n', relErr2(CF(:), B.CF(:)));
        else
            fprintf('\n[CF] Convective wall fluxes not found in benchmark file.\n');
        end

        if isfield(B,'DF')
            fprintf('\n[DF] Current = [% .6e % .6e % .6e % .6e]\n', DF);
            fprintf('[DF] Bench   = [% .6e % .6e % .6e % .6e]\n', B.DF);
            fprintf('[DF] Relative L2 error = %.3e\n', relErr2(DF(:), B.DF(:)));
        else
            fprintf('\n[DF] Diffusive wall fluxes not found in benchmark file.\n');
        end

        if isfield(B,'GHC')
            fprintf('\n[GHC] Current = % .6e\n', GHC);
            fprintf('[GHC] Bench   = % .6e\n', B.GHC);
            fprintf('[GHC] Diff    = % .3e\n', GHC - B.GHC);
        else
            fprintf('\n[GHC] Global heat conservation value not found in benchmark file.\n');
        end

        fprintf('============================================================================\n');
    end
end
