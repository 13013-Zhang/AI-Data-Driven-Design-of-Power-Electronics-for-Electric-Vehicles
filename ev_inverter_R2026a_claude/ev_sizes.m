function s = ev_sizes()
%EV_SIZES  Signal dimensions shared by the model builder and script engine.
s.np  = numel(ev_param_names());
s.xc  = 14;   % controller states
s.xg  = 6;    % modulator / dead-time states
s.xl  = 36;   % previous gates(6) + loss energies(24) + turn-on counts(6)
s.xm  = 3;    % id, iq, theta
s.xd  = 3;    % battery current, capacitor voltage, DC-link voltage
s.xa  = 7;    % running integrals
s.ref = 8;    % u_abc(3), dead-time compensation(3), id_ref, iq_ref
s.aux = 5;    % i_inv, i_a, i_b, i_c, p_bridge_dc
s.y   = 17 + 7 + 30;   % logged signals + integrals + loss accumulators
end
