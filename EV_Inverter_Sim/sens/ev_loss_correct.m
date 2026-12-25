function [Y,X] = ev_loss_correct(Y,W)
%EV_LOSS_CORRECT  AI 模型是按默认冷却液温度、热阻和开关损耗训练的。假设改变时，用这里的平均损耗公式算出"改变前后的比例"来修正 AI 的预测。
% Y：ev_ml_predict 的输出（效率、晶体管结温、二极管结温 ...），W：对应的设计和工况表。X：修正前后的损耗组成（检查用）
% 只用比例，所以公式本身的误差大部分会抵消；最终选出的设计还要用 Simulink 在同样的假设下核对（ev_sens_verify）。
S=ev_scenario; n=height(W); X=zeros(n,8); if S.dTf==0 && S.kRth==1 && S.kSw==1 && S.kE0==1, return, end
dv=unique(W.dev)';
for d=dv
    i=find(strcmp(W.dev,d{1})); D=ev_devices(d{1});            % D 已包含新的假设，下面先还原成默认值
    Tf0=D.Tf-S.dTf; R0=[D.RthT D.RthD]/S.kRth; if D.VCES<=750, V=400; elseif D.VCES<=1200, V=800; else, V=1000; end
    T0=max(Y(i,2:3),Tf0+.01); P0=(T0-Tf0)*6./R0; T=T0;         % 默认假设下，晶体管和二极管的总损耗可由温升反推
    if D.isMos, P0(:,2)=0; end
    op=oper(W(i,:),d{1},V); D0=D; D0.E0=D.E0b;   % AI 的训练数据已包含一倍的小电流开关损耗
     A=comp(D0,W(i,:),op,V,T0,S.kSw,1);  % A 列：晶体管导通 | 二极管导通 | 晶体管开关 | 反向恢复
    for it=1:6
        B=comp(D,W(i,:),op,V,T,1,1);                         % D 里已经乘好所有倍数
        if D.isMos, P=P0(:,1).*sum(B,2)./sum(A,2); T=repmat(Tf0+S.dTf+S.kRth*R0(1)*P/6,1,2);
        else, P=P0.*[sum(B(:,[1 3]),2)./sum(A(:,[1 3]),2) sum(B(:,[2 4]),2)./sum(A(:,[2 4]),2)]; T=Tf0+S.dTf+S.kRth*R0.*P/6; end
        T=min(T,250);
    end
    q=1-Y(i,1)/100; q=q./(1-q).*sum(P,2)./sum(P0,2);           % 损耗 / 输出功率
    Y(i,1)=100./(1+q); Y(i,2:3)=T; X(i,:)=[A B];
end
end
function E=comp(D,W,op,V,Tj,kInDev,k)
% 每个器件类别的平均损耗 (W，六管合计)。kInDev：ev_devices 里已经乘上的开关损耗倍数；k：这里想要的倍数
N=48; th=(0.5:N)*pi/N; I=op(:,1); s=sin(th); i=I.*s; m=op(:,2)/(V/2); ph=op(:,3); n=size(i,1);
d=min(max(.5*(1+m.*sin(th+ph)),0),1);
f=@(tab,T) interp1(D.Tj,tab,min(max(T,D.Tj(1)),D.Tj(end)));
if D.isMos
    r=f(D.Rds,Tj(:,1)); r=r(:); vd0=f(D.Vsd0,Tj(:,2)); vd=f(D.Vsd,Tj(:,2)); vd0=vd0(:); rd=(vd(:)-vd0)/D.Iref; dt=2*D.tdead*W.fsw;
    E(:,1)=3*mean(r.*i.^2,2).*(1-dt); E(:,2)=3*dt.*mean((vd0+rd.*i).*i,2);
else
    r=diff(D.V2,1,2)/diff(D.I2); v=D.V2(:,1)-r*D.I2(1); r=f(r',Tj(:,1)); v=f(v',Tj(:,1)); E(:,1)=3*mean((v(:)+r(:).*i).*i.*d,2);
    r=diff(D.Vd2,1,2)/diff(D.I2); v=D.Vd2(:,1)-r*D.I2(1); r=f(r',Tj(:,2)); v=f(v',Tj(:,2)); E(:,2)=3*mean((v(:)+r(:).*i).*i.*(1-d),2);
end
g=@(kR,R0,x)(1-kR)+kR*(R0*x+D.RgInt)/(R0+D.RgInt); q=ones(n,N); z=strcmp(W.mod,'DPWM'); c=abs(sin(th+ph))>cos(pi/6); q(c&z)=0;   % DPWM：电压峰值附近 60 度不开关
eon=f(D.Eon,Tj(:,1)); eof=f(D.Eoff,Tj(:,1)); er=f(D.Erec,Tj(:,2)); ii=min(i,D.Ig(end)); kk=k/kInDev;
son=reshape(interp1(D.Ig,D.sOn,ii(:),'pchip'),n,N); sof=reshape(interp1(D.Ig,D.sOff,ii(:),'pchip'),n,N);
E(:,3)=kk*3*W.fsw.*mean(q.*(eon(:).*g(D.kRgOn,D.RgOn,W.RgOnX).*son+eof(:).*g(D.kRgOff,D.RgOff,W.RgOffX).*sof),2)*(V/D.Vref)^D.kv;
E(:,3)=E(:,3)+3*W.fsw.*mean(q.*D.E0.*max(0,1-i/D.Ig(2)),2)*(V/D.Vref)^D.kv;      % SiC 小电流时的电容开关损耗，与门极电阻、结温无关
E(:,4)=kk*3*W.fsw.*er(:).*mean(q.*(i/D.Iref).^D.kErecI,2)*(V/D.Vref)^D.kvrec;
end
function P=oper(W,dev,V)
% 工作点：[相电流峰值 | 相电压峰值 | 电压超前电流的角度]。电感按 0.05 一格取值并记住，避免重复计算
persistent C; if isempty(C), C=containers.Map('KeyType','char','ValueType','any'); end
D=ev_devices(dev); n=height(W); P=zeros(n,3); l=round(W.Lscale/.05)*.05; sp=strcmp(W.mod,'SPWM');
[u,~,j]=unique([l sp W.speed W.torque],'rows');
for k=1:size(u,1)
    key=sprintf('%g_%s_%.2f_%d_%.4f_%.4f',V,D.type,u(k,1),u(k,2),u(k,3),u(k,4));
    if ~isKey(C,key)
        M=ev_motor(V,150e3); M.Ld=M.Ld*u(k,1); M.Lq=M.Lq*u(k,1); md='SVPWM'; if u(k,2), md='SPWM'; end
        o=ev_operating_point(M,V,u(k,4),u(k,3),md,0); C(key)=[o.I o.V atan2(o.vq,o.vd)-atan2(o.iq,o.id)];
    end
    P(j==k,:)=repmat(C(key),nnz(j==k),1);
end
end
