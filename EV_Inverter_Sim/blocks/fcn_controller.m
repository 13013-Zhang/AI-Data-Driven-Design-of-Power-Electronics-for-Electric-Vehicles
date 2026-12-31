function [u,delta,dtc] = controller(iabc,th,vdc,P)
%#codegen
% 数字控制器，每个开关周期执行一次。
% PMSM：dq 电流闭环 (FOC)，含前馈解耦、限幅抗饱和；RL：开环 V/f 正弦指令。
% u = 三相归一化指令 (相对 vdc/2)，delta = 六步方波的电压角，dtc = 死区补偿量
persistent xd xq dl
if isempty(xd), xd=0; xq=0; dl=P.delta0; end
k=[0;-2*pi/3;2*pi/3];
if P.pmsm>0
    c=cos(th+k); s=sin(th+k);
    id=2/3*sum(c.*iabc); iq=-2/3*sum(s.*iabc);
    if P.mod==1                                  % 六步：幅值固定，用角度调节转矩
        T=1.5*P.p*(P.lam*iq+(P.Ld-P.Lq)*id*iq);
        Tr=1.5*P.p*(P.lam*P.iqref+(P.Ld-P.Lq)*P.idref*P.iqref);
        dl=dl+P.kdl*P.Tc*(Tr-T);                 % 增益见 ev_params：太大时电流的直流分量会发散
        u=zeros(3,1);
    else
        ed=P.idref-id; eq=P.iqref-iq;
        vd=P.Kpd*ed+xd+P.Rs*P.idref-P.we*P.Lq*iq;
        vq=P.Kpq*eq+xq+P.Rs*P.iqref+P.we*(P.Ld*id+P.lam);
        V=hypot(vd,vq); Vm=P.mmax*vdc/2;
        if V>Vm, vd=vd*Vm/V; vq=vq*Vm/V; else, xd=xd+P.Ki*P.Tc*ed; xq=xq+P.Ki*P.Tc*eq; end
        a=th+1.5*P.we*P.Tc;                      % 补偿一拍计算 + 半拍 PWM 延时
        u=2/vdc*(vd*cos(a+k)-vq*sin(a+k));
    end
else
    a=th+1.5*P.we*P.Tc; u=P.m*P.Vdc/vdc*cos(a+k); dl=0;
end
dtc=zeros(3,1);
if P.dtcomp>0                                    % 死区补偿量，在加零序之后由调制器叠加
    dtc=min(max(iabc/(0.03*P.Inorm),-1),1)*2*P.nd*P.Ts/P.Tc;
end
delta=dl;
end
