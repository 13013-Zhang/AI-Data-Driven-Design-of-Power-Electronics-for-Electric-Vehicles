function [y, xa_n] = ev_logger(t, xm, xd, ref, um, g, vp, aux, xl_n, Te, xa, pv)
%EV_LOGGER  Collects signals and exact running integrals for post-processing.
%   y(1:17)  : t vdc ib iinv ia ib ic id iq id* iq* Te theta v_a0 v_cm um_a g_a+
%   y(18:24) : integrals of v_ab, p_ac, p_dc, i_a^2, i_cap^2, v_cm^2, Te
%   y(25:54) : loss energies (24) and turn-on counts (6)
%#codegen
p = ev_unpack(pv);
iinv = aux(1);
i = aux(2:4);
vdc = xd(3);
vcm = sum(vp)/3 - vdc/2;
icap = xd(1) - iinv;
inc = [vp(1) - vp(2); sum(vp.*i); aux(5); i(1)^2; icap^2; vcm^2; Te];
xa_n = xa + inc*p.dt;
y = [t; vdc; xd(1); iinv; i; xm(1); xm(2); ref(7); ref(8); Te; xm(3); ...
     vp(1); vcm; um(1); g(1); xa_n; xl_n(7:36)];
end
