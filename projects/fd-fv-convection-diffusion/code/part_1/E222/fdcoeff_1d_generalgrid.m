function [A] = fdcoeff_1d_generalgrid(x,x0)
%% *****************************************************************************
% fdcoeff_1d_generalgrid:
%   Computes coefficients of one-dimensional Finite Difference schemes for 
%   a point x0 on an uneven stencil using the stencil points in the vector x
%
% Syntax:
%   [A] = fdcoeff_1d_general(x,x0)
%
% Input:
%   x     : vector with stencil points in ascending order
%   x0    : base point, where derivatives are computed.
%
% Output:
%   A    : r*r array with coefficients of FD schemes on even stencil for the 
%          derivatives m = 0...r-1. Note that powers of dx are included in A
%             [ phi_i^(0)   ]         [ phi_{i-sl} ]
%             [       .     ]         [     .      ]
%             [       .     ]         [ phi_{i-1}  ] 
%             [ phi_i^(m)   ]   = A * [ phi_i      ] 
%             [       .     ]         [ phi_{i+1}  ]
%             [       .     ]         [     .      ]
%             [ phi_i^(r-1) ]         [ phi_{i+sr} ]
%
% Author   : Giulio La Sala
% Version  : final (21/03/2026)
%*******************************************************************************

%% Initlaize
r   = length(x);     % number of stencil points
dx0 = min(diff(x));  % minimum stencil spacing
x   = x/dx0;         % normalize x w.r.t. dx0
x0  = x0/dx0;        % normalize x0 w.r.t. dx0
M   = zeros(r);      % inverse of A (to be assembled)

%% Assemble M 
for row = 1:r
    dx = x(row) - x0;            % normalized distance from expansion point
    for col = 1:r
        m = col - 1;             % derivative order m = 0..r-1
        M(row,col) = (dx^m) / factorial(m);
    end
end

%% Invert M to compute A
A = M \ eye(r);

%% Rescale rows with 1/dx0^(i-1)
for i = 1:r
    m = i - 1;                   % row i corresponds to derivative order m
    A(i,:) = A(i,:) / (dx0^m);
end
end

%% Benchmark test
% benchmark result using these inputs: A = [0,1,0;-1,0,1;4,-8,4]
% Input for test
% x  = [-.5 0 .5];   % stencil points
% x0 = 0;            % evaluation point

% Call the function to compute the finite difference coefficients
% A = fdcoeff_1d_generalgrid(x, x0);
% disp(A);  

%% Script test
% clear; clc; close all;
% 
% dx = 0.1;          % step
% x  = [-dx 0 dx];   % stencil points
% x0 = 0;            % evaluation point
% 
% A = fdcoeff_1d_generalgrid(x,x0);
% fprintf('A:\n')
% disp(A)
% 
% A_expected = [ 0 1 0; -1/(2*dx) 0 1/(2*dx); 1/dx^2 -2/dx^2 1/dx^2 ];
% fprintf('A expected:\n')
% disp(A_expected)
% 
% err = max(abs(A(:) - A_expected(:)));
% fprintf('3-point centered: max abs error = %.3e\n', err);
