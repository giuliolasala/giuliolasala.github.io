function [A,s] = FVconvdiff2D_preprocess(n,L,Pe,problem,fvscheme)
%% *****************************************************************************
% FVconvdiff2D_preprocess
%   Assemble the linear system associated with the steady two-dimensional
%   convection-diffusion heat equation on a square domain [0,L]x[0,L] using
%   a cell-centered Finite Volume Method on a Cartesian structured mesh with
%   square control volumes.
%
%   The function returns:
%     A : sparse coefficient matrix of size (n^2)-by-(n^2)
%     s : source array containing boundary-condition contributions only,
%         of size n-by-n
%
%   Implemented test cases:
%
%     problem = 1 : uniform flow [u,v] = [1,0]
%         West  wall: Dirichlet, T = 0
%         East  wall: Dirichlet, T = 1
%         South wall: Neumann,   dT/dy = 0
%         North wall: Neumann,   dT/dy = 0
%
%     problem = 2 : corner flow [u,v] = [-x,y]
%         West  wall: Dirichlet, T = 0
%         East  wall: Dirichlet, T = 1
%         South wall: Dirichlet, T = x
%         North wall: Neumann,   dT/dy = 0
%
%   Convection discretization:
%     fvscheme = 'cds'  → central differencing
%     fvscheme = 'uds'  → upwind differencing
%
%   Notes:
%   - The implementation follows the standard finite volume strategy:
%       1) build all coefficients as if all cells were internal,
%       2) correct the boundary-adjacent cells,
%       3) assemble the 5-banded sparse matrix using spdiags.
%   - Unknown ordering follows column-major indexing: k = j + (i-1)*n
%     where i is the x-index and j is the y-index.
%   - For a square mesh, dx = dy and therefore the diffusive coefficients are:
%       Dw = De = Ds = Dn = -1
%
% Output:
%   A : sparse system matrix
%   s : source array including BC contributions
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Input checks
% Verify that all inputs are valid before assembling the system.
validateattributes(n,  {'numeric'}, {'scalar','integer','>=',2});
validateattributes(L,  {'numeric'}, {'scalar','real','>',0});
validateattributes(Pe, {'numeric'}, {'scalar','real','>=',0});

assert(problem == 1 || problem == 2, ...
    'problem must be either 1 or 2.');

assert(ischar(fvscheme) || isstring(fvscheme), ...
    'fvscheme must be a character array or string.');

fvscheme = lower(string(fvscheme));
assert(fvscheme == "cds" || fvscheme == "uds", ...
    "fvscheme must be either 'cds' or 'uds'.");

%% PRE-PROCESSING
% Build the linear system: A * T(:) = s(:)
% where T contains the unknown temperatures at the cell centers.

%% (1) Mesh / coordinate arrays
% The domain is discretized into n-by-n square control volumes. Face and
% center coordinates are constructed explicitly for later use in velocity
% evaluation and boundary-condition treatment.
dx = L / n;
xf = 0:dx:L;                       % x-coordinates of cell faces
yf = xf;                           % y-coordinates of cell faces
xc = dx/2 : dx : (L - dx/2);       % x-coordinates of cell centers

%% (2) Convective velocity field at faces (arrays of size n-by-n)
% Face velocities are stored in n-by-n arrays so that each matrix entry
% corresponds to one control volume and one specific face.
if problem == 1
    % Problem 1: uniform flow [u,v] = [1,0]
    UFw = ones(n,n);               % u-velocity at west faces
    UFe = ones(n,n);               % u-velocity at east faces
    VFs = zeros(n,n);              % v-velocity at south faces
    VFn = zeros(n,n);              % v-velocity at north faces

elseif problem == 2
    % Problem 2: corner flow [u,v] = [-x,y]
    % The x-component depends on the x-face position, while the y-component
    % depends on the y-face position.
    UFw = repmat(-xf(1:n),     n, 1);     % west-face u velocity
    UFe = repmat(-xf(2:n+1),   n, 1);     % east-face u velocity
    VFs = repmat( yf(1:n)',    1, n);     % south-face v velocity
    VFn = repmat( yf(2:n+1)',  1, n);     % north-face v velocity

else
    error('Selected problem is not implemented.');
end

%% (3) Convective face fluxes (non-dimensional)
% The finite volume discretization uses the non-dimensional face fluxes
%   F = Pe * (normal velocity component) * (face length)
Aface = dx;

Fw = Pe .* UFw .* Aface;           % west-face convective flux
Fe = Pe .* UFe .* Aface;           % east-face convective flux
Fs = Pe .* VFs .* Aface;           % south-face convective flux
Fn = Pe .* VFn .* Aface;           % north-face convective flux

%% (4) Diffusive coefficients and finite volume coefficients
% For a square Cartesian mesh:
%   Dw = De = -dy/dx = -1
%   Ds = Dn = -dx/dy = -1
D  = -1;
DW = D * ones(n,n);
DE = D * ones(n,n);
DS = D * ones(n,n);
DN = D * ones(n,n);

switch fvscheme

    case "cds"
        % Central differencing for convection.
        % Neighbor coefficients combine diffusive and centered convective
        % contributions according to the standard FV discretization.
        aW = DW - 0.5 * Fw;
        aE = DE + 0.5 * Fe;
        aS = DS - 0.5 * Fs;
        aN = DN + 0.5 * Fn;

        % Diagonal coefficient obtained from the discrete balance.
        aP = -(aW + aE + aS + aN) + (Fe - Fw + Fn - Fs);

        Pcell = Pe * dx;
        if Pcell >= 2
            warning('CDS may produce oscillatory solutions because Pe*dx = %.6g >= 2.', Pcell);
        end

    case "uds"
        % Upwind differencing for convection.
        % The expressions below automatically select the appropriate upwind
        % direction based on the sign of the face convective flux.
        aW = DW - max( Fw, 0);
        aE = DE - max(-Fe, 0);
        aS = DS - max( Fs, 0);
        aN = DN - max(-Fn, 0);

        % Diagonal coefficient obtained consistently with the discrete balance.
        aP = -(aW + aE + aS + aN) + (Fe - Fw + Fn - Fs);

    otherwise
        error("Unknown scheme. Use 'cds' or 'uds'.");
end

%% (5) Boundary conditions and source array
% Boundary conditions are imposed by modifying the coefficients of the cells
% adjacent to the physical boundaries and by adding the corresponding terms
% to the source array s.
s = zeros(n,n);

Tw = 0.0;                          % West wall Dirichlet value
Te = 1.0;                          % East wall Dirichlet value

iW = 1;  iE = n;                   % West/east boundary-adjacent columns
jS = 1;  jN = n;                   % South/north boundary-adjacent rows

% --- West wall: Dirichlet condition T = Tw
% The ghost-cell value is eliminated and its contribution is moved to the
% diagonal coefficient and source term.
aP(:,iW) = aP(:,iW) - aW(:,iW);
s(:,iW)  = s(:,iW)  - 2.0 * aW(:,iW) * Tw;
aW(:,iW) = 0.0;

% --- East wall: Dirichlet condition T = Te
aP(:,iE) = aP(:,iE) - aE(:,iE);
s(:,iE)  = s(:,iE)  - 2.0 * aE(:,iE) * Te;
aE(:,iE) = 0.0;

if problem == 1
    % --- South wall: homogeneous Neumann condition dT/dy = 0
    % Zero normal diffusive flux is enforced by eliminating the south
    % neighbor contribution.
    aP(jS,:) = aP(jS,:) + aS(jS,:);
    aS(jS,:) = 0.0;

    % --- North wall: homogeneous Neumann condition dT/dy = 0
    aP(jN,:) = aP(jN,:) + aN(jN,:);
    aN(jN,:) = 0.0;

elseif problem == 2
    % --- South wall: Dirichlet condition T = x
    % The prescribed boundary value varies along the wall and is evaluated
    % at the x-locations associated with the cell centers.
    Ts = xc;
    aP(jS,:) = aP(jS,:) - aS(jS,:);
    s(jS,:)  = s(jS,:)  - 2.0 * aS(jS,:) .* Ts;
    aS(jS,:) = 0.0;

    % --- North wall: homogeneous Neumann condition dT/dy = 0
    aP(jN,:) = aP(jN,:) + aN(jN,:);
    aN(jN,:) = 0.0;
end

%% (6) Assembly of sparse matrix A
% The 2D coefficient arrays are converted into vectors using Matlab
% column-major ordering. The sparse matrix is then assembled with five
% diagonals corresponding to west, south, center, north, and east couplings.
Nunk = n^2;

aWv = aW(:);
aEv = aE(:);
aSv = aS(:);
aNv = aN(:);
aPv = aP(:);

% Remove non-physical wrap-around couplings in the +/-1 diagonals.
firstOfColumn = 1:n:Nunk;          % Cells with j = 1 have no south neighbor
lastOfColumn  = n:n:Nunk;          % Cells with j = n have no north neighbor
aSv(firstOfColumn) = 0.0;
aNv(lastOfColumn)  = 0.0;

% Shift and pad each diagonal so that spdiags places it correctly.
diagW = [aWv(n+1:end); zeros(n,1)];    % offset -n
diagS = [aSv(2:end); 0];               % offset -1
diagP = aPv;                           % offset  0
diagN = [0; aNv(1:end-1)];             % offset +1
diagE = [zeros(n,1); aEv(1:end-n)];    % offset +n

A = spdiags([diagW, diagS, diagP, diagN, diagE], ...
            [-n, -1, 0, 1, n], Nunk, Nunk);

end