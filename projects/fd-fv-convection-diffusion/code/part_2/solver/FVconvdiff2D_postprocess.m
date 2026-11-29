function [TT,GHC,CF,DF] = FVconvdiff2D_postprocess(T,n,L,Pe,problem,fvscheme)
%% *****************************************************************************
% FVconvdiff2D_postprocess
%   Post-process the numerical solution of the steady two-dimensional
%   convection-diffusion heat problem solved by a cell-centered Finite Volume
%   Method on a square Cartesian mesh.
%
%   The function performs the standard post-processing steps required for the
%   2D finite volume model:
%     1) extend the temperature field to include the wall values,
%     2) compute wall-normal temperature gradients,
%     3) compute convective and diffusive heat fluxes through each wall,
%     4) evaluate the global heat conservation residual.
%
%   Input:
%     T         : Temperature field at cell centers, size n-by-n
%     n         : Number of cells along each spatial direction
%     L         : Side length of the square domain
%     Pe        : Global Peclet number
%     problem   : Problem identifier, either 1 or 2
%     fvscheme  : Convection discretization, either 'cds' or 'uds'
%
%   Output:
%     TT        : Temperature field extended to the walls, size (n+2)-by-(n+2)
%     GHC       : Global heat conservation residual
%     CF        : Net convective wall fluxes,  [W E S N]
%     DF        : Net diffusive wall fluxes,   [W E S N]
%
%   Notes:
%   - The outward unit normal is used on each boundary.
%   - The convective wall flux is defined as: CF = integral( Pe * (n·u) * T dS )
%   - The diffusive wall flux is defined as:  DF = integral( n·grad(T) dS )
%   - For UDS, the boundary face temperature used in the convective flux is
%     selected consistently with the local flow direction at the wall.
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Input checks
% Verify consistency of the input arguments before starting the
% post-processing operations.
validateattributes(n, {'numeric'}, {'scalar','integer','>=',2}, ...
    mfilename, 'n');

validateattributes(T, {'numeric'}, {'size',[n,n]}, ...
    mfilename, 'T');

validateattributes(L, {'numeric'}, {'scalar','real','>',0}, ...
    mfilename, 'L');

validateattributes(Pe, {'numeric'}, {'scalar','real','>=',0}, ...
    mfilename, 'Pe');

assert(problem == 1 || problem == 2, ...
    'problem must be either 1 or 2.');

assert(ischar(fvscheme) || isstring(fvscheme), ...
    'fvscheme must be a character array or string.');

fvscheme = lower(string(fvscheme));
assert(any(fvscheme == ["cds","uds"]), ...
    "fvscheme must be either 'cds' or 'uds'.");

%% POST-PROCESSING
% Extend the temperature field to the domain boundaries and compute wall
% fluxes and global heat conservation.

%% (1) Mesh / coordinate arrays
dx = L / n;
dy = dx;
xf = 0:dx:L;
yf = 0:dy:L;
xc = dx/2 : dx : (L - dx/2);
yc = dy/2 : dy : (L - dy/2); %#ok<NASGU>

%% (2) Convective velocity field at faces (arrays of size n-by-n)
% Rebuild the face velocity field associated with the selected problem.
if problem == 1
    % Problem 1: uniform flow [u,v] = [1,0]
    Uw = ones(n,n);
    Ue = ones(n,n);
    Vs = zeros(n,n);
    Vn = zeros(n,n);

elseif problem == 2
    % Problem 2: corner flow [u,v] = [-x,y]
    Uw = repmat(-xf(1:n),    n, 1);
    Ue = repmat(-xf(2:n+1),  n, 1);
    Vs = repmat( yf(1:n)'  , 1, n);
    Vn = repmat( yf(2:n+1)', 1, n);

else
    error('Selected problem is not implemented.');
end

%% (3) Temperature field extended to the walls
% TT includes one additional layer of points around the interior field so
% that boundary values can be represented explicitly for plotting and flux
% evaluation.
TT = zeros(n+2, n+2);
TT(2:n+1, 2:n+1) = T;

% Physical Dirichlet values prescribed at west and east boundaries.
Tw = 0.0;
Te = 1.0;

if strcmpi(fvscheme,'cds')
    % ----- CDS -----
    % West/East Dirichlet conditions are imposed strongly in the extended
    % wall representation used for post-processing.
    TT(2:n+1, 1)   = Tw;
    TT(2:n+1, n+2) = Te;

    if problem == 1
        % Problem 1:
        % South and north walls satisfy homogeneous Neumann conditions.
        % The zero normal gradient is represented by copying the adjacent
        % interior values to the wall layer.
        TT(1,   2:n+1) = T(1,:);
        TT(n+2, 2:n+1) = T(n,:);

    elseif problem == 2
        % Problem 2:
        % South wall has Dirichlet condition T = x.
        TT(1,   2:n+1) = xc;

        % North wall satisfies homogeneous Neumann condition.
        TT(n+2, 2:n+1) = T(n,:);
    end

elseif strcmpi(fvscheme,'uds')
    % ----- UDS -----
    % For UDS, Dirichlet walls are represented using the numerical boundary
    % temperatures implied by the first-order ghost-point closure.
    %
    % West wall:
    % Tw = 2*Ta - T1, with Ta = 0, hence Tw = -T(:,1)
    TT(2:n+1, 1) = -T(:,1);

    % East wall:
    % For the reconstructed extended field, the downstream UDS wall value is
    % taken equal to the adjacent interior value.
    TT(2:n+1, n+2) = T(:,n);

    if problem == 1
        % South and north walls satisfy homogeneous Neumann conditions.
        TT(1,   2:n+1) = T(1,:);
        TT(n+2, 2:n+1) = T(n,:);

    elseif problem == 2
        % South wall has Dirichlet condition T = x.
        % Since v = 0 on y = 0, the convective south flux vanishes, but the
        % physical boundary value is still retained in the extended field.
        TT(1,   2:n+1) = xc;

        % North wall satisfies homogeneous Neumann condition.
        TT(n+2, 2:n+1) = T(n,:);
    end

else
    error('Unknown scheme.');
end

% Assign corner values for completeness of the extended field.
TT(1,1)       = TT(2,1);
TT(1,n+2)     = TT(2,n+2);
TT(n+2,1)     = TT(n+1,1);
TT(n+2,n+2)   = TT(n+1,n+2);

%% (4) Wall temperature gradients
% Compute wall-normal temperature gradients using the numerical boundary
% expressions consistent with the first-order Dirichlet ghost-point closure.

Ta_w = zeros(n,1);      % West boundary value T = 0
Tb_e = ones(n,1);       % East boundary value T = 1

% West / East wall-normal gradients
dTdx_w = 2*(T(:,1) - Ta_w)/dx;
dTdx_e = 2*(Tb_e  - T(:,n))/dx;

% South / North wall-normal gradients
if problem == 1
    % Problem 1:
    % South and north walls are homogeneous Neumann boundaries.
    dTdy_s = zeros(n,1);
    dTdy_n = zeros(n,1);

elseif problem == 2
    % Problem 2:
    % South wall has Dirichlet condition T = x.
    Ts = xc(:);
    dTdy_s = 2*(T(1,:)' - Ts)/dy;

    % North wall is homogeneous Neumann.
    dTdy_n = zeros(n,1);
end

%% (5) Wall convective velocities
% Evaluate the velocity components on the physical boundaries. These are
% needed to compute the convective contribution to the wall heat fluxes.
if problem == 1
    u_w = ones(n,1);
    u_e = ones(n,1);
    v_s = zeros(n,1);
    v_n = zeros(n,1);

elseif problem == 2
    % For the corner flow u = -x and v = y:
    %   west wall  (x = 0) -> u = 0
    %   east wall  (x = L) -> u = -L
    %   south wall (y = 0) -> v = 0
    %   north wall (y = L) -> v =  L
    u_w = zeros(n,1);
    u_e = -L * ones(n,1);
    v_s = zeros(n,1);
    v_n =  L * ones(n,1);
end

%% (6) Face temperatures used in convective wall fluxes
% The temperature used in the convective wall flux depends on the
% discretization scheme and, for UDS, on the local flow direction at the
% physical boundary.

if strcmpi(fvscheme,'uds')
    % ----- UDS -----
    % West boundary:
    % The west wall is treated using the numerical Dirichlet boundary value
    % associated with the ghost-point formulation.
    Tface_w = -T(:,1);

    % East boundary:
    if problem == 1
        % Problem 1:
        % The flow exits the domain at the east boundary (u > 0), so the UDS
        % face value is taken from the adjacent interior cell.
        Tface_e = T(:,n);

    elseif problem == 2
        % Problem 2:
        % Since u = -x, the east-wall velocity is negative and the flow enters
        % the domain from the east boundary. The UDS boundary face value is
        % therefore reconstructed from the Dirichlet boundary condition using
        % the corresponding ghost-cell relation.
        Tface_e = 2*Te - T(:,n);
    end

    if problem == 1
        % South and north walls are insulating, and v = 0 in this problem.
        % The corresponding face temperatures are kept equal to the adjacent
        % interior values.
        Tface_s = T(1,:)';
        Tface_n = T(n,:)';

    elseif problem == 2
        % South wall:
        % Since v = 0 on y = 0, the convective south flux is zero regardless
        % of the particular face value used. The physical Dirichlet boundary
        % value is retained here.
        Tface_s = xc(:);

        % North wall:
        % At the north boundary the flow exits the domain, so the UDS face
        % value is taken from the adjacent interior cell.
        Tface_n = T(n,:)';
    end

elseif strcmpi(fvscheme,'cds')
    % ----- CDS -----
    % CDS uses the wall values stored in the extended field.
    Tface_w = TT(2:n+1, 1);
    Tface_e = TT(2:n+1, n+2);
    Tface_s = TT(1,     2:n+1)';
    Tface_n = TT(n+2,   2:n+1)';

else
    error('Unknown scheme.');
end

%% (7) Wall heat fluxes and global heat conservation
% Convective wall flux: CF = integral( Pe * (n·u) * T dS )
%
% Diffusive wall flux:  DF = integral( n·grad(T) dS )
%
% The sign convention is based on the outward unit normal vector on each
% boundary.

% Convective wall fluxes
CFw = Pe * sum((-u_w) .* Tface_w) * dx;   % West wall,  n = (-1,0)
CFe = Pe * sum(( u_e) .* Tface_e) * dx;   % East wall,  n = (+1,0)
CFs = Pe * sum((-v_s) .* Tface_s) * dx;   % South wall, n = (0,-1)
CFn = Pe * sum(( v_n) .* Tface_n) * dx;   % North wall, n = (0,+1)

% Diffusive wall fluxes
DFw = sum(-dTdx_w) * dx;
DFe = sum( dTdx_e) * dx;
DFs = sum(-dTdy_s) * dx;
DFn = sum( dTdy_n) * dx;

CF = [CFw, CFe, CFs, CFn];
DF = [DFw, DFe, DFs, DFn];

% Global heat conservation residual
GHC = sum(CF) - sum(DF);

end