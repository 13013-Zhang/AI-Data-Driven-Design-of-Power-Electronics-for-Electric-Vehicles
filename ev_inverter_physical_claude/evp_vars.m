function v = evp_vars(S, thoff, gate_en)
%EVP_VARS  Workspace variables of one case for the physical model.
if nargin < 3, gate_en = 1; end
v = ev_model_vars(S);
p = S.p;  m = S.m;
aT = (p.TjT - 25)/(p.Th - 25);
aD = (p.TjD - 25)/(p.Th - 25);
lin = @(x25, xH, a) x25 + a*(xH - x25);
v.evp_V0 = lin(p.V0_25, p.V0_H, aT);   v.evp_r  = lin(p.r_25,  p.r_H,  aT);
v.evp_Vf = lin(p.Vf_25, p.Vf_H, aD);   v.evp_rd = lin(p.rd_25, p.rd_H, aD);
v.evp_Voc = m.Voc;  v.evp_Rdc = m.Rdc;  v.evp_Ldc = m.Ldc;
v.evp_Cdc = m.Cdc;  v.evp_Resr = m.Resr;
v.evp_pp = m.pp;    v.evp_psi = m.psi;  v.evp_Rs = m.Rs;
v.evp_Ld = m.Ld;    v.evp_Lq = m.Lq;
v.evp_L0 = m.Ld;        % no zero-sequence current (floating star point)
v.evp_wm = S.c.speed*2*pi/60;
v.evp_theta_off = thoff;
v.evp_gate_en = gate_en;
end
