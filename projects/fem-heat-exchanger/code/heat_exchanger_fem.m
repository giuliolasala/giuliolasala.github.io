%% *****************************************************************************
% File: heat_exchanger_fem.m
%   2D finite-element model of the air side of a water/air heat exchanger
%   with staggered tubes:
%     1) steady pressure field (Darcy-type flow, Laplace equation) and
%        velocity from its gradient;
%     2) steady advection-diffusion of temperature with the numerical
%        stabilisation from the course toolbox;
%     3) transient response (implicit Euler) to step changes of the tube
%        temperature.
%
%   Requires the Mesh Toolbox by Prof. Paolo Bardella (Politecnico di Torino),
%   provided with the Numerical Modelling course (01NMFQD): regions,
%   boundaries, mesh2D, FemAssembler. Not included here.
%
%   Authors : Giulio La Sala, Simone Kodra, Sergio Baldo, Michele Blundo
%   Course  : Numerical Modelling, Politecnico di Torino, A.Y. 2024/2025
%*******************************************************************************

clear
close all
clc

%% DOMAIN
% Case parameters
Lx = 6;  
Ly = 13; 
rect_center = [0, 0];

% Pipes parameters
hole_radius = 0.7;

% Coordinates for the two columns of pipes (X)
x_positions = linspace(-Lx/5, Lx/5, 2); 

% Coordinates for the rows of pipes (Y)
n_rows = 6;
dy = Ly / (n_rows + 1);
y_positions = linspace(-Ly/2 + dy, Ly/2 - dy, n_rows);

% Case definition
BOX = regions.rect(rect_center, [Lx, Ly]);

% Generate 6 holes: one per row, alternating columns (zigzag pattern)
PIPES = regions.circle([x_positions(1), y_positions(1)], [hole_radius, hole_radius]);

for i = 1:n_rows
    % Place holes on odd-numbered rows in the first column, and on 
    % even-numbered rows in the second column
    if mod(i, 2) == 1
        x = x_positions(1);  % left
    else
        x = x_positions(2);  % right
    end
    y = y_positions(i);
    PIPES = PIPES + regions.circle([x, y], [hole_radius, hole_radius]);
end

HEX = BOX - PIPES;

% --- VISUALIZE THE GEOMETRY ---
figure;
HEX.Name = 'Heat Exchanger';
HEX.draw();
title('Heat Exchanger cross section')
axis equal;
%% PHYSICAL PARAMETERS
g = 9.81;                               % Gravity acceleration [m/s^2]

rhoAir = 0.824;                         % Air density [kg/m^3]
lambdaAir = 0.026;                      % Thermal conductivity [W/(m K)]
cpAir = 1000;                           % Specific heat capacity [J/(kg K)]
muAir = 1.81e-5;                        % Dynamic viscosity [Pa s]

K = 1;                                  % Darcy constant [m/s]

p_in = 101325;                          % Inflow pressure [Pa]
Delta_p = 52;                           % Pressure drop [Pa]
p_out = p_in - Delta_p;                 % Outflow pressure [Pa]


T_inC = 21;                             % Input temperature[C]
T_regC = 30;                            % Output temperature [C]
T_pipesC = 42;                          % Pipes temperature [C]

T_in = T_inC + 273.15;                  % Input temperature[K]
T_reg = T_regC + 273.15;                % Output temperature [K]
T_pipes = T_pipesC + 273.15;            % Pipes temperature [K]

%% BOUNDARY CONDITIONS FOR PRESSURE PROFILE
% BCs on the pipes
for b = 2:length(HEX.Borders)
    HEX.Borders(b).Bc(:) = boundaries.neumann(0);  
end

% BCs on the box
HEX.Borders(1).Bc(3)=boundaries.dirichlet(p_in);  % Inlet
HEX.Borders(1).Bc(1)=boundaries.dirichlet(p_out); % Outlet 
HEX.Borders(1).Bc(2)=boundaries.neumann(0);
HEX.Borders(1).Bc(4)=boundaries.neumann(0);

% --- VISUALIZE THE BCs ---
figure;
HEX.draw('bc');
title('Heat Exchanger with Boundary Conditions')
axis equal;

%% MESH FOR PRESSURE PROFILE
Me = mesh2D(HEX,1e-2);

% --- VISUALIZE THE MESH ---
figure; 
Me.draw();
title('Heat Exchanger Mesh')
axis equal;

%% BUILDING MATRICES FOR PRESSURE PROFILE
D = FemAssembler.BuildStiffness(Me); 
bD = FemAssembler.BuildDirichlet(Me);

%% SOLVING SYSTEM FOR PRESSURE PROFILE
PressureDof=D\bD;
PressureAll=Me.copyToAllNodes(PressureDof);

% --- VISUALIZE THE PRESSURE PROFILE ---
figure;
Me.draw(PressureAll);
title('Pressure')
axis equal;
xlim([-6, 6])
xlim([-6, 6])

%% VELOCITY PROFILE
[ux,uy] = Me.gradient(PressureAll);
ux= -K * ux;
uy= -K * uy;
v = sqrt(max(ux.^2+uy.^2));

% normalize the velocity to unitary value
ux=ux./v*5;
uy=uy./v*5;

% --- VISUALIZE THE VELOCITY PROFILE ---
figure;
Me.quiver(ux,uy);
title('Velocity Profile')
axis equal;


%% BOUNDARY CONDITIONS FOR TEMPERATURE PROFILE
HEX.mu = lambdaAir;                              
HEX.rho = cpAir * rhoAir;                        
HEX.beta = @(x,y) 0.00001*[Me.interpolate(ux,[x,y]),Me.interpolate(uy,[x,y])];

% BCs on the pipes
for b = 2:length(HEX.Borders)
    HEX.Borders(b).Bc(:)=boundaries.dirichlet(T_pipes,1);
end

% BCs on the box
HEX.Borders(1).Bc(3)=boundaries.dirichlet(T_in);    
HEX.Borders(1).Bc([1,2,4])=boundaries.neumann(0);

% --- VISUALIZE THE BCs ---
figure;
HEX.draw('bc');
title('Heat Exchanger with Boundary Conditions')
axis equal;

%% MESH FOR TEMPERATURE PROFILE
Me_T = mesh2D(HEX,1e-2);
% --- VISUALIZE THE MESH ---
figure;
Me_T.draw;
title('Mesh for Temperature Profile')
axis equal;

% Nodes on the pipes, with Dirichlet B.C.
Dof = Me_T.Nodes.Dof>0; 
DirichletNodesPipes = Me_T.find(1);
DirichletNodesExtBorder = Me_T.find(0); 

%% BUILDING MATRICES FOR TEMPERATURE PROFILE
D=FemAssembler.BuildStiffness(Me_T);
[bConst,bVar]=FemAssembler.BuildDirichlet(Me_T); 
[D,bConst,bVar]=FemAssembler.AddStabilization(Me_T,D,bConst, bVar);

%% SOLVING SYSTEM FOR TEMPERATURE PROFILE
TemperatureDof=D\(bConst+bVar);                % Initial (low) temperature distribution
TemperatureAll=Me_T.copyToAllNodes(TemperatureDof);

% --- VISUALIZE THE TEMPERATURE PROFILE ---
figure; 
Me_T.draw(TemperatureAll);
title('Temperature Profile')
ylabel(colorbar(),'Temperature [K]');

%% TEMPORAL EVOLUTION
[M, mvar] = FemAssembler.BuildMass(Me_T);

periods=60*200;
NumPeriods=15;                 
t_end = periods * NumPeriods;   % Integration time [s]
dt=60;                          % Time step [s]
NumIterations=round(t_end/dt);  % Number of temporal steps

A=(M+D*dt);

Told=T_pipes;
T_b=278.15;
T_c=300.15;

xx=linspace(-3,3,100)';
yy= zeros(length(xx),1);

% we can pre-allocating the vectors for avg input-exit temperature
Tinput=NaN(NumIterations+1,1);   
Toutput=NaN(NumIterations+1,1);    

Tinput(1)=T_pipes;
Toutput(1)=mean(Me_T.interpolate(TemperatureAll,[xx,yy]));    
Time=(0:dt:t_end)/60;


for k=1:NumIterations
    t=k*dt;
    
    if t<5*periods 
        Tin_T=T_pipes;
    elseif t>5*periods && t<10*periods
        Tin_T=T_b;
    elseif t>10*periods
         Tin_T=T_c;
    end
    
    dTin_T=(Tin_T-Told);
    Told=Tin_T;

    TemperatureDof=A\(M*TemperatureDof+bConst*dt+bVar*(Tin_T/T_pipes)*dt-mvar*dTin_T);
    TemperatureAll(Dof)=TemperatureDof;
    

    % --- Spike correction ---
    % Two boundary nodes of this specific mesh show a spurious spike: they are
    % replaced by the mean of two neighbouring nodes (indices depend on the mesh).
    SpikeNodes = [2, 194];  
    SpikeNeighbors = {
    [5502,5518];
    [190, 191];
    };

    for i = 1:length(SpikeNodes)
        sn = SpikeNodes(i);
        neighbors = SpikeNeighbors{i};
        TemperatureAll(sn) = mean(TemperatureAll(neighbors));
    end

    TemperatureAll(DirichletNodesPipes)=Tin_T;
    Tinput(k+1)=Tin_T;
    Toutput(k+1)=mean(Me_T.interpolate(TemperatureAll,[xx yy]));
    
    
    if rem (k,30)==0  
        % we don't plot the solution at each iteration (high time to plot
        % with respect to the time to compute the solution), 
        % we plot the solution every 30 time steps in this case
        subplot(1,2,1);
        hold off;
        Me_T.draw(TemperatureAll,'hidemesh');
        ylim([-8 6]);
        zlim([0 450]);
        clim([273.15 315]);
        view([-65,12]);
        title(sprintf('t = %f s',t));    
        xlabel('x dir [m]');
        ylabel('y dir [m]');
        ylabel(colorbar(),'Temperature [K]');
        subplot(1,2,2);
        plot(Time,Tinput,'r', Time, Toutput,'b');
        legend('Input','Output');
        grid;
        xlabel('Time [minutes]');
        ylabel('Temperature [K]');
        xlim([0, t_end/60]);
        ylim([200, 350]);
        drawnow();
    end
end
