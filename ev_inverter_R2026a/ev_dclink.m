function xd_n = ev_dclink(aux, xd, pv)
%EV_DCLINK  Battery (Voc, R, L) feeding the DC-link capacitor with ESR.
%   xd = [i_batt; v_cap; v_dc]
%#codegen
p = ev_unpack(pv);
iinv = aux(1);
ib = xd(1);  vc = xd(2);
vdc = vc + p.Resr*(ib - iinv);
ibn = ib + p.dt/p.Ldc*(p.Voc - p.Rdc*ib - vdc);
vcn = vc + p.dt/p.Cdc*(ibn - iinv);
xd_n = [ibn; vcn; vcn + p.Resr*(ibn - iinv)];
end
