function S = pcb_motor_ramp(C,J,varargin)
%PCB_MOTOR_RAMP  GM4108H 按单片机程序启动（对齐 1 s，再每秒升 2 Hz）的平均值仿真，看会不会失步。
% 用平均电压代替逐个开关，所以能算十几秒；死区损失按 PCB_48V_motor 核对的 0.8 倍计。LC 滤波的电容在 30 Hz 以下影响很小，这里忽略。
% 转子惯量 3e-5 kg m^2 是按尺寸估计的 [假设]，没有接负载盘。
% 用法：pcb_motor_ramp 跑下面 7 种情况并保存。自定义：pcb_motor_ramp({名称,电压,调制度倍数,每秒升频 Hz,目标 Hz,轴上转矩 Nm},惯量,'Rm',11.1/2)；'off',0.01 表示调制度再加 0.01（补偿死区损失）
def=nargin<1; if nargin<2, J=3e-5; end
if def, C={'24 V，现在的程序',24,1,2,30,0;'48 V，程序不改',48,1,2,30,0;'48 V，调制度减半',48,0.5,2,30,0;'48 V，减半，轴上 0.03 Nm',48,0.5,2,30,0.03;'48 V，减半，轴上 0.147 Nm',48,0.5,2,30,0.147;'48 V，减半，直接 50 Hz 启动',48,0.5,Inf,50,0;'48 V，减半，每秒 2 Hz 升到 50 Hz',48,0.5,2,50,0}; end
h=2e-5; nd=50; S=struct([]);
for c=1:size(C,1)
    P=pcb_case('Vdc',C{c,2},'motor',1,'M',0.3,'f1',10); P.off=0; for j=1:2:numel(varargin), P.(varargin{j})=varargin{j+1}; end, L=P.Lm+P.L; Rt=P.Rm+P.DCR; k=C{c,3}; acc=C{c,4}; ftar=C{c,5}; TL=C{c,6}; Tend=17; if ~isinf(acc), Tend=max(17,4+(ftar-1)/acc); end, n=round(Tend/h); Vd=0.8*4/pi*P.td*P.fsw*P.Vdc;
    x=0.3/11; wm=0; id=0; iq=0; th=0; m=0.2*k+P.off; rp=0; f=1; if isinf(acc), f=ftar; m=min(0.14+0.0098*f,0.5)*k+P.off; end, D=zeros(floor(n/nd),6); r=0;      % x 机械角；转子初始偏 0.3 rad 电角度
    for i=1:n
        t=i*h; al=t<1&&~isinf(acc); if al, fo=0; mt=0.2*k+P.off; else, f=min(f+acc*h*(~isinf(acc)),ftar); if isinf(acc), f=ftar; end, fo=f; mt=min(0.14+0.0098*f,0.5)*k+P.off; end
        m=m+max(min(mt-m,0.5*h),-0.5*h); rp=min(rp+h/0.5,1); th=th+2*pi*fo*h; A=m*rp*P.Vdc/2; e=11*x; I=hypot(id,iq); g=Vd*min(I/0.05,1)/max(I,1e-6);
        vd=A*cos(th-e)-g*id; vq=A*sin(th-e)-g*iq; we=11*wm;
        id=id+h/L*(vd-Rt*id+we*L*iq); iq=iq+h/L*(vq-Rt*iq-we*(L*id+P.lam)); Te=1.5*11*P.lam*iq;
        wm=wm+h/J*(Te-(P.T0+TL)*max(min(wm/0.5,1),-1)); x=x+h*wm;
        if mod(i,nd)==0, r=r+1; D(r,:)=[t fo 11*wm/2/pi I 1.5*(id^2+iq^2)*P.Rm th-11*x]; end
    end
    q=D(:,1)>Tend-1; ok=abs(mean(D(q,3))-ftar)<0.05*ftar; il=find(abs(D(:,6))>2*pi,1); fl=NaN; if ~isempty(il), fl=D(il,2); end
    S(c).name=C{c,1}; S(c).D=D; S(c).ok=ok; S(c).flost=fl; S(c).Imax=max(D(:,4)); S(c).Pcu=max(movmean(D(:,5),500)); S(c).Iend=mean(D(q,4)); S(c).PcuEnd=mean(D(q,5));
    fprintf('%s：同步=%d 失步频率 %.1f Hz，电流峰值 %.2f A，电机铜损最大 %.1f W，末段 %.2f A / %.1f W，末段转速 %.1f Hz\n',C{c,1},ok,fl,S(c).Imax,S(c).Pcu,S(c).Iend,S(c).PcuEnd,mean(D(q,3)));
end
if def, save(fullfile(fileparts(mfilename('fullpath')),'results','motor_ramp.mat'),'S'); end
end
