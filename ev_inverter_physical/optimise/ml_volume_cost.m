function [vol, cost, fit] = ml_volume_cost(x, Vdc)
%ML_VOLUME_COST  Volume [cm^3] and parts cost [USD] of designs x (one per row).
%   Volume: capacitor bank (box volumes) + cold plate. The module package is
%   the same HybridPACK family in all cases and is not included.
%   Cost: capacitors + cold plate + power module.
k = ml_costdata();
ip = 1 + (Vdc == 800);
V = prod(k.cooler.dim_mm, 2).'/1000;                        % [cm^3]
lr = log(k.cooler.R_K_kW);
fit.pv = polyfit(lr, log(V), 1);                            % V = a R^b
fit.pc = polyfit(lr, log(k.cooler.price), 1);
fit.R2_vol  = r2(log(V), polyval(fit.pv, lr));
fit.R2_cost = r2(log(k.cooler.price), polyval(fit.pc, lr));
N = round(x(:,2));  R = x(:,3);  dev = round(x(:,5));
vcap = prod(k.cap(ip).dim_mm)/1000;
vol  = N*vcap + exp(polyval(fit.pv, log(R)));
mp = k.module_price(ip,:).';
cost = N*k.cap(ip).price_USD + exp(polyval(fit.pc, log(R))) + mp(dev);
end
function v = r2(y, yh)
v = 1 - sum((y - yh).^2)/sum((y - mean(y)).^2);
end
