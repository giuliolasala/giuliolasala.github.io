function [T, solve_time, iter, relres, resHist] = FVconvdiff2D_solver( ...
    A, s, n, linsolver, tol, maxIter, omega, storeHist)
%% *****************************************************************************
% FVconvdiff2D_solver
%   Solve the linear algebraic system associated with the steady 2D
%   convection-diffusion finite volume discretization:
%
%       A * T(:) = s(:)
%
%   The function supports either a direct sparse solve using Matlab's
%   backslash operator or stationary iterative methods:
%
%       - Jacobi
%       - Gauss-Seidel
%       - Successive Over-Relaxation (SOR)
%
%   Input:
%     A          : Sparse system matrix of size (n^2)-by-(n^2)
%     s          : Source array of size n-by-n
%     n          : Number of cells along each spatial direction
%     linsolver  : Linear solver identifier ('direct', 'jacobi', 'gs', or 'sor')
%     tol        : Relative residual tolerance for iterative methods
%     maxIter    : Maximum number of iterations for iterative methods
%     omega      : Relaxation factor used only by SOR
%     storeHist  : Logical flag for storing residual history
%
%   Output:
%     T          : Temperature field at cell centers, size n-by-n
%     solve_time : CPU time required to solve the linear system
%     iter       : Number of iterations performed
%     relres     : Final relative residual
%     resHist    : Residual history (if requested)
%
%   Notes:
%   - The right-hand side is obtained by vectorizing the source array: b = s(:)
%   - The solution vector is reshaped back to matrix form: T = reshape(x,[n,n])
%
%   Author        : Giulio La Sala
%   Version       : Final (21/03/2026)
%*******************************************************************************

%% Input checks
% Validate the number of cells and define default values for optional solver
% parameters when they are not explicitly provided.
validateattributes(n, {'numeric'}, {'scalar','integer','>=',2}, ...
    mfilename, 'n');

if nargin < 8 || isempty(storeHist)
    storeHist = false;
end

if nargin < 7 || isempty(omega)
    omega = 1.5;
end

if nargin < 6 || isempty(maxIter)
    maxIter = 20000;
end

if nargin < 5 || isempty(tol)
    tol = 1e-10;
end

assert(ischar(linsolver) || isstring(linsolver), ...
    'linsolver must be a character array or string.');
linsolver = lower(string(linsolver));

assert(any(linsolver == ["direct","jacobi","gs","sor"]), ...
    "linsolver must be 'direct', 'jacobi', 'gs', or 'sor'.");

%% LINEAR SOLVER
% Solve the linear system:
%   A * x = b
% where:
%   - x is the vector of unknown temperatures,
%   - b is obtained from the source array s(:).

%% (1) Dimensions, right-hand side, and consistency checks
% The system size must be consistent with an n-by-n temperature field.
N = n^2;
b = s(:);

assert(issparse(A) && all(size(A) == [N, N]), ...
    'A must be a sparse matrix of size (n^2)-by-(n^2).');
assert(numel(b) == N, ...
    'The vectorized source array s(:) must have length n^2.');

% Initialize outputs.
resHist = [];
iter    = 0;
relres  = NaN;

%% (2) Start CPU-time measurement
% The elapsed time is measured only for the actual solution phase.
tstart = tic;

%% (3) Direct or iterative solution of the linear system
switch linsolver

    case "direct"
        % Matlab backslash operator performs a sparse direct solve.
        x = A \ b;

        % Compute the relative residual of the final solution.
        r = b - A*x;
        relres = norm(r,2) / max(norm(b,2), eps);
        iter = 0;

        if storeHist
            resHist = relres;
        end

    case {"jacobi","gs","sor"}
        % Start stationary iterative methods from the zero vector.
        x = zeros(N,1);

        % Split the system matrix as:
        %   A = D + L + U
        % where:
        %   D = diagonal part
        %   L = strict lower triangular part
        %   U = strict upper triangular part
        Dmat = spdiags(diag(A), 0, N, N);
        Lmat = tril(A, -1);
        Umat = triu(A,  1);

        % Define the inverse action of the iteration matrix associated with
        % the selected stationary method.
        switch linsolver
            case "jacobi"
                % Jacobi uses only the diagonal part D.
                invM_apply = @(rhs) (Dmat \ rhs);

            case "gs"
                % Gauss-Seidel uses the lower triangular part D+L.
                invM_apply = @(rhs) ((Dmat + Lmat) \ rhs);

            case "sor"
                % SOR uses D + omega*L in the left-hand side update.
                invM_apply = @(rhs) ((Dmat + omega*Lmat) \ rhs);
        end

        % Use ||b|| as scaling factor for the relative residual.
        bnorm = max(norm(b,2), eps);

        for k = 1:maxIter

            switch linsolver
                case "jacobi"
                    % Jacobi iteration: x^(k+1) = D^{-1} [ b - (L+U)x^(k) ]
                    xnew = invM_apply(b - (Lmat + Umat) * x);

                case "gs"
                    % Gauss-Seidel iteration: (D+L)x^(k+1) = b - Ux^(k)
                    xnew = invM_apply(b - Umat * x);

                case "sor"
                    % SOR iteration: (D + omega L)x^(k+1) = omega b - [omega U + (omega-1)D]x^(k)
                    rhs  = omega*b - (omega*Umat + (omega-1)*Dmat) * x;
                    xnew = invM_apply(rhs);
            end

            % Compute residual of the new iterate.
            r = b - A*xnew;
            relres = norm(r,2) / bnorm;

            % Store convergence history if requested.
            if storeHist
                resHist(k,1) = relres;
            end

            % Update iterate and iteration counter.
            x = xnew;
            iter = k;

            % Stop when the prescribed tolerance is reached.
            if relres < tol
                break;
            end
        end

    otherwise
        error("Unknown solver. Use 'direct', 'jacobi', 'gs', or 'sor'.");
end

%% (4) Stop CPU-time measurement
solve_time = toc(tstart);

%% (5) Reshape vector solution into temperature field
T = reshape(x, [n, n]);

end
