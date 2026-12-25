function car = carrier(t,P)
%#codegen
% 对称三角载波 -1..1，周期 P.Tc
car=1-4*abs(mod(t/P.Tc+1e-9,1)-0.5);
end
