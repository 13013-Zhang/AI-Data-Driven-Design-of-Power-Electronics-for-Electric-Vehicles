function evp_diagnose(dev)
%EVP_DIAGNOSE  2 ms run of the physical model, checked piece by piece.
%   Uses the models already built. No files are changed.
if nargin < 1, dev = 'SiC'; end
T = 2e-3;
off = evp_calibrate(dev, 400);
c = ev_config('dev',dev, 'dt_target',100e-9, 'n_tj',1);
S = ev_setup(c);
v = evp_vars(S, off);
v.ev_Tstop = T;  v.ev_dec = 1;
[Y, tsens, cal] = evp_sim(S, ['evp_inverter_' upper(dev)], v);
N = min(size(Y,1), size(cal,1));
t = Y(1:N,1);  vdc = Y(1:N,2);  i = Y(1:N,5:7);
th = mod(S.m.pp*cal(1:N,1) + off, 2*pi);
vp = cal(1:N,2:4);
fprintf('\n===== diagnose %s, offset %.4f rad =====\n', dev, off);
fprintf('Initial: vdc %.1f V (target %.0f), i = [%.2f %.2f %.2f] A\n', vdc(2), S.m.Voc, i(2,:));

% A. does the pole voltage follow the upper gate of leg a?
ga = Y(1:N,17);
ok = abs(vp(:,1) - ga.*vdc) < 0.05*abs(vdc) + 10;
fprintf('A. leg a pole voltage matches gate: %.2f %% of samples\n', 100*mean(ok));

% B. replay the MEASURED pole voltages through the phase-1 motor equations
x = [Y(1,8); Y(1,9); th(1)];
ip = zeros(N,3);  ph = [0 -2*pi/3 2*pi/3];
ip(1,:) = x(1)*cos(th(1)+ph) - x(2)*sin(th(1)+ph);
for k = 1:N-1
    x = ev_pmsm(vp(k+1,:).', [x(1); x(2); th(k)], S.pv);
    ip(k+1,:) = x(1)*cos(th(k+1)+ph) - x(2)*sin(th(k+1)+ph);
end
M = find(t <= 0.3e-3);               % early part, before things run away
scale = max(abs(ip(M,:)), [], 'all');
fprintf('B. current, first 0.3 ms: error if sensor sign +1: %.3f, if -1: %.3f (relative)\n', ...
    max(abs(i(M,:) - ip(M,:)), [], 'all')/scale, max(abs(-i(M,:) - ip(M,:)), [], 'all')/scale);
G = (ip(M,:)*[1;0;0])\(i(M,1));
fprintf('   best-fit gain measured/predicted, phase a: %.3f\n', G);

% C. same start (zero current) with the phase-1 plant, for comparison
S1 = S;  S1.xm0 = [0;0;0];  S1.xd0 = [0; S.m.Voc; S.m.Voc];
S1.nsteps = N;  S1.j1 = ceil(N/S1.dec);  S1.dec = 1;
Y1 = ev_sim_script(S1);
fprintf('C. refs: id %.0f A, iq %.0f A\n', S.p.id1, S.p.iq1);
fprintf('  t(ms) |  phase-1: id     iq   vdc |  physical: id      iq    vdc    Te_sensor\n');
for tk = [0.02 0.05 0.1 0.2 0.3 0.5 0.8 1.2 1.6 2.0]*1e-3
    k = min(N, find(t >= tk - S.p.dt/2, 1));  if isempty(k), k = N; end
    k1 = min(k, size(Y1,1));
    fprintf('  %5.2f |  %12.0f %6.0f %5.0f |  %12.0f %7.0f %6.0f %10.0f\n', ...
        tk*1e3, Y1(k1,8), Y1(k1,9), Y1(k1,2), Y(k,8), Y(k,9), vdc(k), tsens(k));
end
figure('Name',['diagnose ' dev]);
subplot(3,1,1); plot(t*1e3, i, t*1e3, ip, '--'); ylabel('i_{abc} (A)'); grid on
title('solid: measured,  dashed: motor equations fed with measured voltage')
subplot(3,1,2); plot(t*1e3, Y(1:N,8:11)); ylabel('i_d i_q and refs (A)'); grid on
subplot(3,1,3); plot(t*1e3, vdc); ylabel('v_{dc} (V)'); xlabel('Time (ms)'); grid on
end
