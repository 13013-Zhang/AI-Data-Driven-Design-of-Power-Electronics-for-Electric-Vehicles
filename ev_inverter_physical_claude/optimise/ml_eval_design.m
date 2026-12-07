function [y, info] = ml_eval_design(cfg, Vdc, x)
%ML_EVAL_DESIGN  Simulate one design at all operating points.
%   y: 1 x (n_out*n_op), ordered [outputs of OP1, outputs of OP2, ...]
n_op = numel(cfg.op_speed);  n_out = numel(ml_outputs());
y = zeros(1, n_out*n_op);
info.n_sim = 0;  t0 = tic;
for j = 1:n_op
    r = ev_run_case(ml_case(cfg, Vdc, x, j), cfg.engine);
    y((j-1)*n_out + (1:n_out)) = [r.P_loss_W, max(r.Tj_T_C, r.Tj_D_C), ...
        r.Vdc_ripple_Vpp, r.I_cap_rms_A, r.THD_i_pct, r.Te_err_pct];
    info.n_sim = info.n_sim + r.n_sim;
end
info.time_s = toc(t0);
end
