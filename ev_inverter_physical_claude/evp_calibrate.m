function off = evp_calibrate(dev, Vdc)
%EVP_CALIBRATE  Spin the machine with all switches off and read the back-EMF.
%   Finds the offset between the shaft sensor and the PMSM d axis, and checks
%   that the block really has the intended flux linkage and phase order.
if nargin < 1, dev = 'SiC'; end
if nargin < 2, Vdc = 400; end
mdl = ['evp_inverter_' upper(dev)];
c = ev_config('Vdc',Vdc, 'dev',dev, 'speed',1000, 'torque',10, 'dt_target',1e-6);
S = ev_setup(c);
v = evp_vars(S, 0, 0);
v.ev_Tstop = 20e-3;  v.ev_dec = 1;
[Y, ~, cal] = evp_sim(S, mdl, v);
% row 1 is the unit-delay initial value, row 2 the first solved physical state
i0 = max(abs(Y(2,5:7)));
fprintf('Initial state: max |i| = %.3g A, vdc = %.1f V\n', i0, Y(2,2));
if i0 > 1 || abs(Y(2,2) - S.m.Voc) > 0.01*S.m.Voc
    error('evp_calibrate: wrong initial state (expect 0 A and %.0f V).', S.m.Voc);
end
k = round(size(cal,1)/10):size(cal,1);
th = S.m.pp*cal(k,1);
if th(end) < th(1), error('Shaft turns backwards: swap ports R and C of Speed_Source.'); end
[off, amp, seq, res] = evp_fit_angle(th, cal(k,2) - cal(k,3), cal(k,3) - cal(k,4));
expect = sqrt(3)*S.p.we*S.m.psi;
fprintf('Calibration: offset %.2f deg, back-EMF %.2f V (expected %.2f V), residual %.2g\n', ...
    off*180/pi, amp, expect, res);
if abs(amp/expect - 1) > 0.01 || res > 0.01 || abs(seq + 2*pi/3) > 0.02
    error(['evp_calibrate failed: amplitude ratio %.3f, phase step %.1f deg ' ...
        '(want -120), residual %.3g. Check PMSM parameters and phase wiring.'], ...
        amp/expect, seq*180/pi, res);
end
end
