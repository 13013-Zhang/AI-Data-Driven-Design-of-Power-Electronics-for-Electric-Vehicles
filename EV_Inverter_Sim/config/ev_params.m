function [P,ok,msg] = ev_params(C,Tj)
%EV_PARAMS  把工况 C 和结温 Tj=[晶体管 二极管] 换算成两个模型共用的数值结构体 P。
if nargin<2, Tj=[100 100]; end
D = ev_devices(C.dev); ok=true; msg='';
P.Ts=C.Ts; P.fsw=C.fsw; P.Tc=round(1/C.fsw/C.Ts)*C.Ts; P.Vdc=C.Vdc;
mods={'SIXSTEP','SPWM','THIPWM','SVPWM','DPWM'}; P.mod=find(strcmp(mods,C.mod));
if isempty(P.mod), error('未知调制方式 %s，可选：%s',C.mod,strjoin(mods,', ')); end
P.nd=max(1,round(C.tdead/C.Ts)); P.dtcomp=C.dtcomp*(P.mod>1);
P.mmax=1+(P.mod>2)*(2/sqrt(3)-1);
P.Cdc=C.Cdc; P.ESR=C.ESR; P.Rbat=C.Rbat; P.Lbat=C.Lbat;
% ---- 器件：按并联数折算 ----
np=D.np; P.isMos=double(D.isMos);
ti=@(y,T) interp1(D.Tj,y,min(max(T,D.Tj(1)),D.Tj(end)));
if D.isMos
    P.V0=0; P.r=ti(D.Rds,Tj(1))/np;
    V0d=ti(D.Vsd0,Tj(2)); P.Vd0=V0d; P.rd=(ti(D.Vsd,Tj(2))-V0d)/D.Iref/np;
    if strcmp(C.dev,'simos100'), P.rd=(ti(D.Vsd,Tj(2))-V0d)/100; end
else
    rr=diff(D.V2,1,2)/diff(D.I2); vv=D.V2(:,1)-rr*D.I2(1); P.V0=ti(vv',Tj(1)); P.r=ti(rr',Tj(1))/np;
    rr=diff(D.Vd2,1,2)/diff(D.I2); vv=D.Vd2(:,1)-rr*D.I2(1); P.Vd0=ti(vv',Tj(2)); P.rd=ti(rr',Tj(2))/np;
end
gOn =(1-D.kRgOn) +D.kRgOn *(C.RgOn +D.RgInt)/(D.RgOn +D.RgInt);
gOff=(1-D.kRgOff)+D.kRgOff*(C.RgOff+D.RgInt)/(D.RgOff+D.RgInt);
P.Ig=linspace(0,D.Ig(end)*np,25);
P.Eon =np*ti(D.Eon, Tj(1))*gOn *interp1(D.Ig*np,D.sOn, P.Ig,'pchip');
P.Eon=P.Eon+np*D.E0*max(0,1-P.Ig/(D.Ig(2)*np));     % SiC 小电流时的电容开关损耗
P.Eoff=np*ti(D.Eoff,Tj(1))*gOff*interp1(D.Ig*np,D.sOff,P.Ig,'pchip');
P.Erec=np*ti(D.Erec,Tj(2))*(P.Ig/(D.Iref*np)).^D.kErecI;
P.Vref=D.Vref; P.kv=D.kv; P.kvrec=D.kvrec;
P.Tj=Tj; P.Goff=1e-6;
% ---- 负载 ----
P.pmsm=double(strcmp(C.load,'PMSM')); M=ev_motor(C.Vdc,C.Prated); M.Ld=M.Ld*C.Lscale; M.Lq=M.Lq*C.Lscale;   % Lscale = 电机电感相对基准的倍数

P.p=M.p; P.lam=M.lam; P.Ld=M.Ld; P.Lq=M.Lq; P.Rs=M.Rs; P.Tmax=M.Tpk; P.Inorm=M.Imax;
P.kdl=0; P.idref=0; P.iqref=0; P.id0=0; P.iq0=0; P.delta0=0; P.m=C.m; P.R=1; P.L=1e-3;
if P.pmsm
    [op,ok,msg]=ev_operating_point(M,C.Vdc,C.torque,C.speed,C.mod, ...
        0.58*C.Rbat*abs(C.torque)*C.speed*2*pi/60/C.Vdc + 4/pi*C.tdead*C.fsw*C.Vdc);
    P.we=op.we; P.idref=op.id; P.iqref=op.iq; P.id0=op.id; P.iq0=op.iq; P.delta0=atan2(op.vq,op.vd);
    if P.mod==1                                            % 六步方波：角度环增益和不带直流分量的初始电流
        U=op.V; A=[-P.Rs/P.Ld P.we*P.Lq/P.Ld;-P.we*P.Ld/P.Lq -P.Rs/P.Lq]; B=[-U*sin(P.delta0)/P.Ld;U*cos(P.delta0)/P.Lq];
        P.kdl=30/(1.5*P.p*[(P.Ld-P.Lq)*op.iq P.lam+(P.Ld-P.Lq)*op.id]*(-A\B));   % 角度环带宽 30 rad/s，除以转矩对角度的稳态变化率 (Nm/rad)
        if isfield(C,'x0') && ~isempty(C.x0), P.id0=C.x0(1); P.iq0=C.x0(2); P.delta0=C.x0(3);   % 接着上一次仿真的状态
        else, x=sixstep_x0(P,A); P.id0=x(1); P.iq0=x(2); end
    end
else
    P.we=2*pi*C.f1; m=C.m; if P.mod==1, m=4/pi; end    % 六步方波幅值固定，按同功率、同功率因数折算负载
    Z=1.5*(m*C.Vdc/2)^2*C.pf/C.Prl; P.R=Z*C.pf; P.L=Z*sqrt(1-C.pf^2)/P.we;
    if ~isempty(C.Lload), P.L=C.Lload; end
end
P.idc0=0; P.f1=P.we/2/pi; P.wm=P.we/P.p;
wc=2*pi*C.fsw/20; P.Kpd=P.Ld*wc; P.Kpq=P.Lq*wc; P.Ki=P.Rs*wc;
k0=[0;-2*pi/3;2*pi/3]; P.i0=P.id0*cos(k0)-P.iq0*sin(k0);
% ---- 模型 B 用的表格（折算到实际母线电压） ----
P.Ion=[0 1 linspace(P.Ig(end)/24,P.Ig(end),24)]; P.Von=P.V0+P.r*P.Ion; P.Von(1)=0;
P.EonV=P.Eon*(P.Vdc/P.Vref)^P.kv; P.EoffV=P.Eoff*(P.Vdc/P.Vref)^P.kv; P.ErecV=P.Erec*(P.Vdc/P.Vref)^P.kvrec;
P.Tstop=(C.nSettle+C.nMeas)/P.f1;
end
function x=sixstep_x0(P,A)
% 理想六步方波稳态电流在电角度 0 时的 id、iq（含谐波，三相都没有直流分量）。每 60 度电压矢量不动，在 dq 坐标里匀速后退
F=zeros(5); F(1:2,1:2)=A; F(1,3)=1/P.Ld; F(2,4)=1/P.Lq; F(2,5)=-P.we*P.lam/P.Lq; F(3,4)=P.we; F(4,3)=-P.we;
a=P.delta0+pi/6; z=[2/3*P.Vdc*[cos(a);sin(a)];1];           % 一段开始时的电压矢量
E=expm(F*(pi/3/P.we)); x=(eye(2)-E(1:2,1:2))\(E(1:2,3:5)*z);  % 每段首尾电流相同
E=expm(F*(mod(a,pi/3)/P.we)); y=E*[x;z]; x=y(1:2);
end
