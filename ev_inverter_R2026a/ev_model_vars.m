function v = ev_model_vars(S)
v.ev_pv = S.pv;   v.ev_dt = S.p.dt;   v.ev_Tstop = S.Tstop;  v.ev_dec = S.dec;
v.ev_xc0 = S.xc0; v.ev_xg0 = S.xg0;   v.ev_xl0 = S.xl0;
v.ev_xm0 = S.xm0; v.ev_xd0 = S.xd0;   v.ev_xa0 = S.xa0;
end
