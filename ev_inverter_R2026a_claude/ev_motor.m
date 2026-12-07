function m = ev_motor(Vclass)
%EV_MOTOR  IPMSM + battery + DC link of the two vehicle platforms.
%   The 800 V machine is the 400 V machine rewound with twice the turns
%   (R,L x4, flux x2), so both give the same torque at half the current.
%   Representative values for a ~150 kW traction drive (ASSUMED).
k = Vclass/400;
m.pp  = 4;                 % pole pairs
m.Rs  = 8e-3   * k^2;      % stator resistance [ohm]
m.Ld  = 0.12e-3* k^2;      % d-axis inductance [H]
m.Lq  = 0.30e-3* k^2;      % q-axis inductance [H]
m.psi = 0.070  * k;        % PM flux linkage [Wb]
m.Imax= 650    / k;        % current limit [A peak]
m.Voc = Vclass;            % battery open-circuit voltage [V]
m.Rdc = 0.06 * k;          % battery + cable resistance [ohm]
m.Ldc = 4e-6;              % battery cable inductance [H]
if Vclass == 400
    m.Cdc = 500e-6;  m.Resr = 0.5e-3;
elseif Vclass == 800
    m.Cdc = 300e-6;  m.Resr = 0.8e-3;
else
    error('ev_motor: Vdc class must be 400 or 800.');
end
end
