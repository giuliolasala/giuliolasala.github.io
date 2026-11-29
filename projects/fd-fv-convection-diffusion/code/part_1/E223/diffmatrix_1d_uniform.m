function [D] = diffmatrix_1d_uniform(der,N,dx,a,b)
%% *****************************************************************************
% diffmatrix_1d_uniform:
%   Computes 1D Finite Difference differentiation matrix for derivative 'der' 
%   on a grid with 'N' points and uniform grid spacing 'dx', using a stencil 
%   'a' points to the left and 'b' points to the right on the interior of 
%   the domain, and increasingly off-centered stencils with r=a+b+1 points
%   near the domain boundaries.
%
% Syntax:
%   [D] = diffmatrix_1d_uniform(der,N,dx,a,b)
%
% Input:
%   der   : derivative approximated by differentation matrix 
%   N     : number of grid points in
%   dx    : uniform grid spacing
%   a,b   : stencil points to the left/right of evaluation point (b optional)
%
% Output:
%   D     : N*N diffenreation matrix (N=length(x)), where row 'N' contains FD
%           coefficients for approximation of derivative 'der' in grid poin 'N'
%             [ phi_1^(der) ]         [ phi_1     ]
%             [       .     ]         [     .     ]
%             [       .     ]         [ phi_{i-1} ] 
%             [ phi_1^(der) ]  =  D * [ phi_i     ] 
%             [       .     ]         [ phi_{i+1} ]
%             [       .     ]         [     .     ]
%             [ phi_N^(der) ]         [ phi_N     ]
%
% Author   : Giulio La Sala
% Version  : final (21/03/2026) 
%*******************************************************************************

%% Initlaize
if nargin<5, b=a; end                % set b=a if not specified in input
r   = a+b+1;                         % number of stencil points
D   = spalloc(N,N,N*r);              % initialize diff. matrix as sparse

%% Assemble differentiation matrix

% --- 1) Compute FD coefficients for interior points (constant centered stencil) ---
% fdcoeff_1d_evengrid returns an r-by-r matrix containing the coefficients
% for derivatives m = 0,...,r-1 scaled by dx^m.
Aint = fdcoeff_1d_evengrid(a,b);     

% Extract coefficients for the required derivative 'der'
% Row (der+1) corresponds to derivative of order 'der'
% Divide by dx^der to obtain properly scaled differentiation weights.
cint = Aint(der+1,:)' / (dx^der);    


% --- 2) Loop over all grid points ---
for i = 1:N
    
    % Determine tentative centered stencil starting index
    j0 = i - a;  
    
    % Shift stencil if it extends beyond left boundary
    if j0 < 1
        j0 = 1;    % enforce one-sided stencil near left boundary
        
    % Shift stencil if it extends beyond right boundary
    elseif j0 + r - 1 > N
        j0 = N - r + 1;  % enforce one-sided stencil near right boundary
    end
    
    % Column indices corresponding to stencil points
    cols = j0 : (j0 + r - 1);    
    
    % Determine how many stencil points lie to the left and right of i
    % relative to the actual shifted stencil
    a_loc = i - j0;
    b_loc = (j0 + r - 1) - i;
    
    
    % --- 3) Select coefficients: interior vs boundary ---
    if (a_loc == a) && (b_loc == b)
        % Interior point: reuse previously computed centered coefficients
        c = cint;
    else
        % Boundary point: compute off-centered stencil coefficients
        Ab = fdcoeff_1d_evengrid(a_loc,b_loc);
        c  = Ab(der+1,:)' / (dx^der);
    end
    
    % --- 4) Insert coefficients into sparse differentiation matrix ---
    D(i, cols) = c;
end
