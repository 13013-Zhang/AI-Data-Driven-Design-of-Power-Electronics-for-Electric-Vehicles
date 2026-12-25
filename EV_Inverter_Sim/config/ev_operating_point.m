function [op,ok,msg] = ev_operating_point(M,Vdc,T,n,mod,Vloss)
%EV_OPERATING_POINT  求给定转矩、转速下的 id/iq 指令（MTPA + 弱磁）。
% 六步方波的电压幅值固定为 2/pi*Vdc，因此改为求解 |v| = 2/pi*Vdc 的工作点。
% Vloss = 母线内阻压降与死区造成的可用相电压损失 (V)，保证弱磁区电流环仍有电压裕量
if nargin<6, Vloss=0; end
we = n*2*pi/60*M.p; id = linspace(-M.Imax,M.Imax*0.6,40001);
iq = T./(1.5*M.p*(M.lam+(M.Ld-M.Lq)*id));
I = hypot(id,iq); vd = M.Rs*id-we*M.Lq*iq; vq = M.Rs*iq+we*(M.Ld*id+M.lam); v = hypot(vd,vq);
ok = true; msg = '';
switch mod
    case 'SIXSTEP', Vmax = 2/pi*Vdc;  k = find(diff(sign(v-Vmax))~=0 & I(1:end-1)<=M.Imax & iq(1:end-1)*sign(T)>0);
    case 'SPWM',    Vmax = Vdc/2*0.95-Vloss;       k = find(v<=Vmax & I<=M.Imax & id<=0);
    otherwise,      Vmax = Vdc/sqrt(3)*0.95-Vloss; k = find(v<=Vmax & I<=M.Imax & id<=0);
end
if isempty(k), ok=false; msg=sprintf('%s 在 %g rpm、%g Nm 下没有可行工作点（电压或电流超限）',mod,n,T); k=1; end
[~,j] = min(I(k)); k = k(j);
op = struct('id',id(k),'iq',iq(k),'vd',vd(k),'vq',vq(k),'we',we,'I',I(k),'V',v(k),'Vmax',Vmax);
end
