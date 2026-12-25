function [vp,idc,E] = inverter(g,i,vdc,P)
%#codegen
% 三相两电平桥臂：开关函数 + 器件压降 + 损耗。
% vp = 桥臂中点对直流负端电压；E = 累计能量 [晶体管导通 二极管导通 Eon Eoff Erec]，六管合计 (J)
persistent S Ea
if isempty(S), S=[0;0;0]; Ea=zeros(5,1); end
vp=zeros(3,1); idc=0;
ks=(vdc/P.Vref)^P.kv; kr=(vdc/P.Vref)^P.kvrec;
for x=1:3
    gh=g(2*x-1)>0; gl=g(2*x)>0; ix=i(x); a=abs(ix); up=S(x);
    if gh, up=1; elseif gl, up=0; elseif ix>0, up=0; elseif ix<0, up=1; end    % 死区内由二极管续流
    fwd=(up>0)==(ix>0);                          % 电流正向流过晶体管
    gated=(up>0&&gh)||(up==0&&gl);
    if gated && (fwd || P.isMos>0)               % 晶体管/同步整流沟道导通
        if fwd, v=P.V0+P.r*a; else, v=min(P.r*a,P.Vd0+P.rd*a); end
        Ea(1)=Ea(1)+v*a*P.Ts;
    else                                         % 二极管导通
        v=P.Vd0+P.rd*a; if a==0, v=0; end
        Ea(2)=Ea(2)+v*a*P.Ts;
    end
    if ix>0, vp(x)=up*vdc-v; else, vp(x)=up*vdc+v; end
    if up~=S(x)                                  % 换流：判断是主动管硬开通还是关断
        if (up>0)==(ix>0)
            Ea(3)=Ea(3)+ks*interp1(P.Ig,P.Eon,min(a,P.Ig(end)));
            Ea(5)=Ea(5)+kr*interp1(P.Ig,P.Erec,min(a,P.Ig(end)));
        else
            Ea(4)=Ea(4)+ks*interp1(P.Ig,P.Eoff,min(a,P.Ig(end)));
        end
        S(x)=up;
    end
    idc=idc+up*ix;
end
E=Ea;
end
