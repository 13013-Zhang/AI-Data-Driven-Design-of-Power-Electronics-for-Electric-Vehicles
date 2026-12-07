function S = ev_setup(c)
%EV_SETUP  Case options -> parameter vector, initial states and timing.
m = ev_motor(c.Vdc);
d = ev_device(c.Vdc, c.dev);
if ~isnan(c.Cdc), m.Cdc = c.Cdc; end
if ~isnan(c.ESR), m.Resr = c.ESR; end
if ~isnan(c.tdead), d.tdead = c.tdead; end
p.modid = ev_mod_id(c.mod);
% time base: an integer number of steps per half carrier period
p.fsw   = c.fsw;
p.Nhalf = max(20, round(1/(2*c.fsw*c.dt_target)));
p.dt    = 1/(2*c.fsw*p.Nhalf);
p.ndead = round(d.tdead/p.dt);
p.dtc   = c.dtc;
p.we    = c.speed*2*pi/60*m.pp;
fe      = p.we/(2*pi);
% operating points (same current references for every modulation method)
vlim = 0.95*c.Vdc/sqrt(3);
[p.id1, p.iq1] = ev_op_point(m, c.torque, p.we, vlim);
p.t_step = c.t_step;
if isnan(c.torque2)
    p.id2 = p.id1;  p.iq2 = p.iq1;  p.t_step = 1e9;
else
    [p.id2, p.iq2] = ev_op_point(m, c.torque2, p.we, vlim);
end
% current-loop PI: bandwidth fbw, integrator zero one decade below it
fbw = min(1000, c.fsw/10);
wc  = 2*pi*fbw;
p.Kpd = wc*m.Ld;         p.Kpq = wc*m.Lq;
p.Kid = p.Kpd*wc/10;     p.Kiq = p.Kpq*wc/10;
if p.modid == 1, p.umax = 1; else, p.umax = 2/sqrt(3); end
f = {'Rs','Ld','Lq','psi','pp','Voc','Rdc','Ldc','Cdc','Resr'};
for k = 1:numel(f), p.(f{k}) = m.(f{k}); end
f = {'type','V0_25','V0_H','r_25','r_H','Vf_25','Vf_H','rd_25','rd_H', ...
     'Eon_25','Eon_H','Eoff_25','Eoff_H','Err_25','Err_H','Iref','Vref', ...
     'ki_T','ki_D','kv_T','kv_D','Th'};
for k = 1:numel(f), p.(f{k}) = d.(f{k}); end
p.TjT = 100;  p.TjD = 100;          % first guess, updated iteratively
names = ev_param_names();
pv = zeros(numel(names),1);
for k = 1:numel(names), pv(k) = p.(names{k}); end
% simulation length and analysis window
dec = max(1, round(c.t_log/p.dt));
Tlog = dec*p.dt;
Tset = max(c.t_settle, c.n_settle/fe);
j0 = ceil(Tset/Tlog);
j1 = j0 + round(c.n_meas/fe/Tlog);
if isfinite(c.t_step) && ~isnan(c.torque2)     % transient run
    j0 = ceil((c.t_step + Tset)/Tlog);   % measure after the new steady state
    j1 = j0 + round(c.n_meas/fe/Tlog);
end
S.nsteps = j1*dec + 1;
S.Tstop  = (S.nsteps - 1)*p.dt;
S.dec = dec;  S.j0 = j0;  S.j1 = j1;  S.fe = fe;
% initial states close to steady state
sz = ev_sizes();
P0 = 1.5*((m.Rs*p.id1 - p.we*m.Lq*p.iq1)*p.id1 + ...
          (m.Rs*p.iq1 + p.we*(m.Ld*p.id1 + m.psi))*p.iq1);
ib0 = P0/m.Voc;
v0  = m.Voc - m.Rdc*ib0;
vd0 = m.Rs*p.id1 - p.we*m.Lq*p.iq1;
vq0 = m.Rs*p.iq1 + p.we*(m.Ld*p.id1 + m.psi);
tha = p.we*0.5*p.Nhalf*p.dt;
ph  = [0; -2*pi/3; 2*pi/3];
u0  = (vd0*cos(tha+ph) - vq0*sin(tha+ph))/(v0/2);
S.xc0 = zeros(sz.xc,1);
S.xc0(1) = m.Rs*p.id1;  S.xc0(2) = m.Rs*p.iq1;
S.xc0(3:5) = u0;
S.xg0 = zeros(sz.xg,1);
S.xl0 = zeros(sz.xl,1);
S.xm0 = [p.id1; p.iq1; 0];
S.xd0 = [ib0; v0; v0];
S.xa0 = zeros(sz.xa,1);
S.p = p;  S.pv = pv;  S.m = m;  S.d = d;  S.c = c;
end
