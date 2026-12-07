function [obj, g, z] = ml_assess(cfg, Vdc, X, Y, margin)
%ML_ASSESS  Objectives and constraints from simulated or predicted outputs.
%   obj = [weighted loss ratio 100-eta (%), volume (cm^3), cost (USD)]
%   g   = constraints, feasible when all <= 0:
%         [Tj (K), DC ripple (% Vdc), capacitor current (A), torque error (%), THD (%)]
%   margin: 1 x size(Y,2) safety margins added to the outputs ([] = none)
n_out = numel(ml_outputs());  n_op = numel(cfg.op_speed);  n = size(X,1);
if nargin < 5 || isempty(margin), margin = zeros(1, n_out*n_op); end
k = ml_costdata();  cap = k.cap(1 + (Vdc == 800));
col = @(i) (0:n_op-1)*n_out + i;
Pl = Y(:,col(1));  Po = ml_pout(cfg, Vdc);
eta = 100*sum(cfg.op_weight.*Po)./((Pl + repmat(Po, n, 1))*cfg.op_weight(:));
[vol, cost] = ml_volume_cost(X, Vdc);
obj = [100 - eta, vol, cost];
d1 = ev_device(Vdc, cfg.devices{1});  d2 = ev_device(Vdc, cfg.devices{2});
Tmax = [d1.Tjmax; d2.Tjmax];
up = @(i) max(Y(:,col(i)) + repmat(margin(col(i)), n, 1), [], 2);
Tj  = up(2);
rip = up(3);
Ic  = up(4);
te  = max(abs(Y(:,col(6))) + repmat(margin(col(6)), n, 1), [], 2);
thd = Y(:, col(5)) + repmat(margin(col(5)), n, 1);
g = [Tj - (Tmax(round(X(:,5))) - cfg.lim.Tj_margin), ...
     100*rip/Vdc - cfg.lim.ripple_pct, ...
     Ic - round(X(:,2))*cap.Irms, ...
     te - cfg.lim.te_err_pct, ...
     thd(:,n_op) - cfg.lim.thd_pct];
z.eta = eta;  z.Tj = Tj;  z.ripple_pct = 100*rip/Vdc;  z.Icap = Ic;
end
