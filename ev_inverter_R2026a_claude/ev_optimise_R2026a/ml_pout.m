function P = ml_pout(cfg, Vdc)
%ML_POUT  Commanded electrical output power of each operating point [W].
m = ev_motor(Vdc);
P = zeros(1, numel(cfg.op_speed));
for j = 1:numel(P)
    we = cfg.op_speed(j)*2*pi/60*m.pp;
    [id, iq] = ev_op_point(m, cfg.op_torque(j), we, 0.95*Vdc/sqrt(3));
    P(j) = 1.5*((m.Rs*id - we*m.Lq*iq)*id + (m.Rs*iq + we*(m.Ld*id + m.psi))*iq);
end
end
