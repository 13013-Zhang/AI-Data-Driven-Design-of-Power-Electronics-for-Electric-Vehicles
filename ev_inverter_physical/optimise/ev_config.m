function c = ev_config(varargin)
%EV_CONFIG  Options for one simulation case (name/value pairs override defaults).
%   c = ev_config('Vdc',800,'dev','SiC','mod','DPWM1','fsw',20e3)
c.Vdc      = 400;        % nominal battery voltage class: 400 or 800 [V]
c.dev      = 'SiC';      % 'IGBT' or 'SiC'
c.mod      = 'SVPWM';    % SPWM THIPWM SVPWM DPWMMAX DPWMMIN DPWM0 DPWM1 DPWM2
c.fsw      = 10e3;       % carrier frequency [Hz]
c.speed    = 4000;       % mechanical speed held by the dynamometer [rpm]
c.torque   = 180;        % torque command [Nm]
c.torque2  = NaN;        % torque command after t_step (NaN = no step)
c.t_step   = Inf;        % time of torque step [s]
c.Cdc      = NaN;        % DC-link capacitance [F] (NaN = default of voltage class)
c.tdead    = NaN;        % dead time [s] (NaN = default of device)
c.dtc      = 1;          % dead-time compensation 1 = on, 0 = off
c.dt_target= 50e-9;      % requested plant time step [s]
c.t_settle = 4e-3;       % minimum settling time before measuring [s]
c.n_settle = 2;          % minimum settling time in fundamental periods
c.n_meas   = 4;          % measurement window in fundamental periods
c.t_log    = 1e-6;       % logging interval [s]
c.Tcool    = 65;         % coolant temperature [degC]
c.n_tj     = 2;          % electro-thermal iterations (>=1)
c.tj_tol   = 0;          % >0: stop when Tj changes less than this [K] (n_tj = maximum)
c.ESR      = NaN;        % DC-link capacitor ESR [ohm] (NaN = default of voltage class)
c.Rhs      = 0;          % extra cooling-path resistance shared by all switches [K/W]
if mod(numel(varargin),2) ~= 0, error('ev_config: use name/value pairs.'); end
for k = 1:2:numel(varargin)
    if ~isfield(c, varargin{k}), error('ev_config: unknown option "%s".', varargin{k}); end
    c.(varargin{k}) = varargin{k+1};
end
end
