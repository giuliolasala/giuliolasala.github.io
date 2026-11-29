function [A] = fdcoeff_1d_evengrid(a,b)
%% *****************************************************************************
% fdcoeff_1d_evengrid: 
%   Computes coefficients of one-dimensional Finite Difference schemes on 
%   an even grid using 'a' points to the left and 'b' points to the 
%   right for a total of 'r = a + b + 1' points in the stencil.
%
% Syntax :
%   [A] = fdcoeff_1d_evengrid(a,b)
%
% Input  :
%   a    : number of stencil points to the left
%   b    : number of stencil points to the right
%
% Output :
%   A    : r*r array with coefficients of FD schemes on even stencil for the 
%          derivatives m = 0...r-1. Note that powers of dx are extracted from A
%             [ phi_i^(0)            ]         [ phi_{i-a} ]
%             [ phi_i^(1)*dx         ]         [     .     ]
%             [ phi_i^(2)*dx^2       ]         [ phi_{i-1} ] 
%             [       .              ]   = A * [ phi_i     ] 
%             [       .              ]         [ phi_{i+1} ]
%             [       .              ]         [     .     ]
%             [ phi_i^(r-1)*dx^(r-1) ]         [ phi_{i+b} ]
%
% Author   : Giulio La Sala
% Version  : final (21/03/2026)
%*******************************************************************************

%% Initlaize
r = a+b+1;           % number of stencil points
M = zeros(r);        % inverse of A (to be assembled)

%% Assemble M 
for row = 1:r
    j = (row - 1) - a;          % maps row=1..r to j=-a..b
    for col = 1:r
        m = col - 1;            % derivative/order index m = 0..r-1
        M(row,col) = (j^m) / factorial(m);
    end
end

%% Invert M to compute A
A = M \ eye(r);
end

%% Benchmark test 
% benchmark result using these inputs: A = [0,1,0;-1/2,0,1/2;1,-2,1]
% Input for test
% a = 1;    % stencil points to the left
% b = 1;    % stencil points to the right

% Call the function to compute the finite difference coefficients
% A = fdcoeff_1d_evengrid(a, b);
% disp(A);  

