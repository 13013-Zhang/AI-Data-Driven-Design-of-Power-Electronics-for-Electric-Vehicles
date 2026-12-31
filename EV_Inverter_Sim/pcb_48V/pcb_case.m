function P = pcb_case(varargin)
%PCB_CASE  自制 48 V 三相逆变板的参数。用法 P = pcb_case('Vdc',48,'M',0.9,'mod','SVPWM','Rload',4.7)
% 出处标记：[原理图] 嘉立创工程；[手册] 器件手册表格；[图] 手册曲线读数；[实物] 用户说明；[假设] 没有数据
P = struct('Vdc',48,'M',0.9,'mod','SVPWM','Rload',4.7,'Tj',25,'DCR',0.5,'ESR',0.25,'td',1e-6,'fsw',10e3,'f1',50, ...
    'dfix',[0.1 0 0],'en',[1 1 1],'nSettle',0.25,'nMeas',1,'Tstop',[],'kR',1,'Itest',4,'motor',0,'kdt',0.8,'TL',0,'Rm',9.4/2,'Lm',2e-3,'lam',0.0182,'I0',0.07,'Ts',1e-7);
for k=1:2:numel(varargin)
    if ~isfield(P,varargin{k}), error('没有参数 %s',varargin{k}); end
    P.(varargin{k})=varargin{k+1};
end
P.modid = find(strcmp({'SPWM','SVPWM','FIXED'},P.mod)); P.dmax=0.95;      % [实物] 占空比上限 95%
if isempty(P.modid), error('mod 只能是 SPWM、SVPWM、FIXED'); end
P.Tc=1/P.fsw; P.dd=P.td/P.Tc;                                             % 死区：上下管各让 td/2
% ---- 母线 ----
P.Lsrc=1e-6; P.Rsrc=0.02;               % [假设] 电源线
P.Cel=220e-6; P.ESL=15e-9;              % [实物] 两只 220 uF/100 V；ESR 每只 0.25 ohm、ESL [假设]，手册查不到
P.Cf=1e-6; P.Rf=0.02;                   % [原理图] C3 薄膜电容 MPE105J100V（型号 1 uF，图上标 0.1 uF）；ESR [假设]
P.Lloop=10e-9+2*(4.5e-9+7.5e-9);         % 走线 10 nH [假设] + 两只 MOS 管引脚电感 [手册]，集中成一个电感
P.Gdamp=1/20;                            % [假设] 高频阻尼（趋肤、引线损耗），用实测振铃峰值核对
% ---- IRF540NPbF，Rev 2.1 ----
Kp=3.8;                                 % [图3] 25C：sqrt(Id) 对 Vgs 的斜率
P.K=2*Kp^2; P.Vth=3.6-0.006*(P.Tj-25);  % [图3] 阈值；温度系数 -6 mV/K [假设]
kT=interp1([-20 0 25 40 60 80 100 120 140 160 175],[0.68 0.81 1 1.13 1.33 1.55 1.8 2.05 2.33 2.65 2.9],P.Tj);   % [图4]
P.Rds=37e-3*kT*P.kR;                    % [图1] 典型值 37 mohm；手册最大值 44 mohm 用 kR=44/37
P.RD=P.Rds-1/(P.K*(10-P.Vth))-1e-3; P.RS=1e-3;
P.Cv =[1 2 3 5 10 15 20 30 50];         % [图5]
P.Ciss=[2620 2430 2320 2180 2030 1990 1975 1965 1960]; P.Crss=[775 575 460 330 130 75 52 38 33]; P.Coss=[1725 1290 1080 830 540 380 295 245 220];
P.nd=1.35; P.Isd=1*exp(-0.74/(P.nd*0.02569)); P.TT=505e-9/16;            % [图7] 体二极管；反向恢复 Qrr 505 nC @16 A [手册]
P.VfD=0.74-0.0015*(P.Tj-25); P.RonD=0.02;                                 % 快速模型的体二极管折线 [图7]
Q=@(V) interp1([0 P.Cv 100],cumtrapz([0 P.Cv 100],[2500 P.Coss P.Coss(end)]),V)*1e-12; P.Ceq=2*Q(P.Vdc)/P.Vdc;   % 两只管输出电荷的等效电容
% ---- 驱动 UCC21520 与栅极 ----
P.V12=12; P.Roh=1.5; P.Rol=0.55;        % [手册] 导通瞬间由 1.47 ohm 的 N 管上拉
P.Iq=1.0e-3; P.Cboot=100e-9;            % [手册] VDDA 静态电流；[原理图]
P.VfB=0.75; P.RonB=0.55;                % RS1M：1.3 V @1 A [原理图]，拐点 [假设]
P.Rg=100; P.VfG=0.65; P.RonG=4; P.CjG=2e-12; P.Rpd=10e3; P.Cgs=1e-9;       % [原理图]；1N4148W 1.25 V @150 mA
% ---- 输出滤波与负载 ----
P.L=1.2e-3; P.Cd=4.7e-6; P.Rcd=5e-3;    % [原理图]；DCR 每相 0.5 ohm [用户实测，表笔短接 0 ohm]；C10-C12 为相间接法
% ---- 稳态初值，缩短启动过程 ----
if P.motor, P.Rload=1e6; end
w=2*pi*P.f1; ph=[0;-2*pi/3;2*pi/3]; A=P.M*P.Vdc/2; if P.modid==3, A=0; end
Y=1/P.Rload+1j*w*3*P.Cd; Vo=A/(1+(P.DCR+1j*w*P.L)*Y); I=Vo*Y;
P.vo0=real(Vo*exp(1j*ph)); P.iL0=real(I*exp(1j*ph));
P.vab0=[P.vo0(1)-P.vo0(2); P.vo0(3)-P.vo0(2); P.vo0(1)-P.vo0(3)];        % C10 U-V, C11 W-V, C12 U-W
if P.modid==3, m=P.dfix(:)*P.Vdc; P.vab0=[m(1)-m(2); m(3)-m(2); m(1)-m(3)]; end
P.isrc0=1.5*real(Vo*conj(I))/P.Vdc;
% ---- GM4108H 电机（motor=1）：TL 为轴上负载转矩 Nm ----
% 11 对极 [手册]；两根线之间 9.4 ohm，三组相同 [用户实测 2026-12-30]，每相一半；手册写 11.1 ohm，旧结果用的是 11.1/2，存在 results_Rm_11p1
% 磁链 0.0182 Vs 由空载 20 V、约 540 rpm 推算 [估算]；电感 2 mH [假设]；摩擦转矩由空载电流 I0 = 0.07 A 推算
% 用 12 V 速度闭环的实测 M（30/60/90 rpm：0.12/0.195/0.265）反推，磁链约 0.0121、I0 约 0.037 A；用这组值时 12 V、10 Hz 开环能转，和实物一致。见 pcb_study3
P.pm=11; P.T0=1.5*P.pm*P.lam*P.I0; P.th0=0; P.idq0=[0 0]; P.Tmax=0;
if P.motor
    A=A-P.kdt*4/pi*P.td*P.fsw*P.Vdc;      % 死区造成的电压损失；kdt 由仿真核对
    Zs=P.DCR+1j*w*P.L; Yc=3j*w*P.Cd; Vth=A/(1+Zs*Yc); Z=P.Rm+1j*w*P.Lm+Zs/(1+Zs*Yc); th=linspace(-pi,pi,20001); Im=(Vth-1j*w*P.lam*exp(1j*th))/Z; q=Im.*exp(-1j*th); Te=1.5*P.pm*P.lam*imag(q);
    P.Tmax=max(Te)-P.T0; k=find(diff(sign(Te-P.TL-P.T0))~=0); if isempty(k), error('负载转矩超过最大同步转矩，电机会失步'); end
    [~,j]=min(abs(Im(k))); k=k(j); P.th0=th(k); P.idq0=[real(q(k)) imag(q(k))]; Vo=Vth-Im(k)*Zs/(1+Zs*Yc); I=Im(k)+Vo*Yc;
    P.vo0=real(Vo*exp(1j*ph)); P.iL0=real(I*exp(1j*ph)); P.vab0=[P.vo0(1)-P.vo0(2); P.vo0(3)-P.vo0(2); P.vo0(1)-P.vo0(3)]; P.isrc0=1.5*real(A*conj(I))/P.Vdc;
end
if isempty(P.Tstop), P.Tstop=(P.nSettle+P.nMeas)/P.f1; end
P.vgL0=P.V12*P.en(:);                                                    % t=0 时三个下管导通
P=rmfield(P,'mod');                     % 模型只接受数值参数；调制方式已转成 modid
end
