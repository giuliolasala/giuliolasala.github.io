function [D] = diffmatrix_1d_general(der,x,a,b)
%% *****************************************************************************
% diffmatrix_1d_general:
%   Computes 1D Finite Difference differentiation matrix for derivative 'der' 
%   on a grid vector 'x' using a stencil 'a' points to the left and 'b' points 
%   to the right on the interior of the domain, and increasingly off centered
%   stencils with r=a+b+1 points near the domain boundaries.
%
% Syntax:
%   [D] = diffmatrix_1d_general(der,x,a,b)
%
% Input:
%   der   : derivative approximated by differentation matrix 
%   x     : vector with grid points in ascending order
%   a,b   : stencil points to the left/right of evaluation point (b optional)
%
% Output:
%   D     : N*N diffenreation matrix (N=length(x)), where row 'n' contains FD
%           coefficients for approximation of derivative 'der' in grid poin 'n'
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
if nargin<4, b=a; end                % set b=a if not specified in input
r   = a+b+1;                         % number of stencil points
N   = length(x);                     % number of grid points
D   = spalloc(N,N,N*r);              % initialize diff. matrix as sparse

%% Assemble differentiation matrix
for i = 1:N
    
    % ---- choose stencil start index (attempt centered) ----
    s = i - a;
    if s < 1
        s = 1;
    elseif s + r - 1 > N
        s = N - r + 1;
    end
    
    cols = s : (s + r - 1);      % stencil indices
    x_stencil = x(cols);         % stencil coordinates
    x0 = x(i);                   % evaluation point
    
    % ---- compute FD weights on general grid ----
    A = fdcoeff_1d_generalgrid(x_stencil, x0);  % matrice (der+1) x r
    c = A(der+1,:);                             % pesi per la derivata 'der'
    
    D(i, cols) = c;
end

end

  