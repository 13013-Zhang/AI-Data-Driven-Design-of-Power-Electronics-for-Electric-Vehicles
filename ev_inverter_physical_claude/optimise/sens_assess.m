function [obj, g] = sens_assess(cfg, Vdc, X, Y, margin, price)
%SENS_ASSESS  ml_assess with price factors [IGBT, SiC, capacitor, cold plate].
[obj, g] = ml_assess(cfg, Vdc, X, Y, margin);
if all(price == 1) || isempty(X), return, end
k = ml_costdata();
[~, ~, fit] = ml_volume_cost(X, Vdc);
ip = 1 + (Vdc == 800);
dev = round(X(:,5));
module = k.module_price(ip,:).';
f = price(1:2).';
caps = round(X(:,2))*k.cap(ip).price_USD;
cooler = exp(polyval(fit.pc, log(X(:,3))));
obj(:,3) = f(dev).*module(dev) + price(3)*caps + price(4)*cooler;
end
