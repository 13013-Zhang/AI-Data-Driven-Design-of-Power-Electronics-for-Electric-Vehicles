function fig_scope(redo)
%FIG_SCOPE  12 V 空载示波器实测和仿真的比较。图存到 scope（中文）和 en/scope（英文），数据表存到 pcb_48V/results_scope。
%  fig_scope        读已算好的频谱并画图；没有时先读 Oscilloscope_Data 里的 CSV（约 1 分钟）
%  fig_scope(true)  重新读 CSV
% CH1 = U 相，CH2 = V 相，都对母线负端；母线电压用万用表的 11.55 V。实测取 2 个基波周期，仿真取 1 个，仿真按 11.55/11.57 换算。
% 电流 THD 是由电压谱推算的，没有测电流：每相 Rm = 4.7 ohm [实测]，Lm = 2 mH [假设]，不计反电动势。
if nargin<1, redo=false; end
here=fileparts(mfilename('fullpath')); ev=fileparts(here); raw=fullfile(fileparts(ev),'Oscilloscope_Data'); r3=fullfile(ev,'pcb_48V','results_3V'); out=fullfile(ev,'pcb_48V','results_scope'); if ~isfolder(out), mkdir(out); end
N=["1_svpwm100_bridge" "2_svpwm040_bridge" "3_spwm040_bridge" "4_spwm090_bridge" "5_svpwm100_output" "6_spwm040_output"]; S=["SVPWM100" "SVPWM040" "SPWM040" "SPWM090" "SVPWM100" "SPWM040"]; nm=["SVPWM M=1.00" "SVPWM M=0.40" "SPWM M=0.40" "SPWM M=0.90" "SVPWM M=1.00" "SPWM M=0.40"];
mf=fullfile(out,'scope_spectra.mat'); if redo||~isfile(mf), D=calc(N,S,nm,raw,r3,out); save(mf,'D'); else, D=load(mf); D=D.D; end
g=getenv('FIG_LANG'); setenv('FIG_LANG','zh'); z=onCleanup(@() setenv('FIG_LANG',g));      % 中英文文字都在这里写好，不用 af 的自动翻译
draw(D,nm,N,"zh",fullfile(here,'scope')); draw(D,nm,N,"en",fullfile(here,'en','scope'));
end
function D=calc(N,S,nm,raw,r3,out)
Vb=11.55; h=5e-8; n=8e5; T=table; Z=table; rd=@(f) readmatrix(fullfile(raw,f),'NumHeaderLines',12,'Delimiter',',');
for k=0:6
    if k==0, b="0_zero"; else, b=N(k); end
    u=zeros(1e6,2); for c=1:2, x=rd(b+"_CH"+c+".csv"); u(:,c)=x(:,2); end, clear x
    if k==0, z=sp(u(1:n,1)-u(1:n,2),2); fprintf('零点：CH1 %.1f mV，CH2 %.1f mV；CH1-CH2 每个 50 Hz 倍频最大 %.2f mV\n',1e3*mean(u),1e3*max(z(2:2001))); continue, end
    a=load(fullfile(r3,"scope_12V_nl_"+S(k)+".mat")); if k<5, w=double(a.leg(:,1:2)); else, w=double(a.out(:,1:2)); end, w=w*Vb/11.57;
    g=u(1:n,:); Hm=[sp(g(:,1),2) sp(g(:,1)-g(:,2),2)]; Hs=[sp(w(:,1),1) sp(w(:,1)-w(:,2),1)];
    X=fft(g)/n*2; gr=abs(X(401,1)/X(401,2)); g2=g; g2(:,1)=g2(:,1)/gr; Hg=sp(g2(:,1)-g2(:,2),2);        % 两个通道在 10 kHz 的增益比
    [M,q]=met(Hm(:,2),std(g(:,1)-g(:,2),1)); Q=met(Hs(:,2),std(w(:,1)-w(:,2),1)); G=met(Hg,std(g2(:,1)-g2(:,2),1));
    for j=1:numel(q), T=[T;table(N(k),nm(k),q(j),M(j),G(j),Q(j),100*(M(j)/Q(j)-1),'VariableNames',{'file','case','quantity','measured','measured_gain_matched','simulated','measured_vs_sim_percent'})]; end %#ok<AGROW>
    writetable(table((0:2000)'*50,Hm(:,1),Hs(:,1),Hm(:,2),Hs(:,2),'VariableNames',{'freq_Hz','CH1_measured_Vrms','U_simulated_Vrms','lineUV_measured_Vrms','lineUV_simulated_Vrms'}),fullfile(out,"spectrum_"+N(k)+".csv"));
    % 对齐：先按线电压基波相位，再在 +-60 us 内按波形对齐
    v=g(1:4e5,1)-g(1:4e5,2); vs=repelem(w(:,1)-w(:,2),2); e=exp(-2j*pi*50*(0:4e5-1)'*h); s0=-round(angle(sum(v.*e)/sum(vs.*e))/(2*pi)*4e5); C=ifft(fft(v).*conj(fft(vs))); s=s0+(-1200:1200); [~,i]=max(real(C(mod(s,4e5)+1))); s0=s(i); ws=circshift(repelem(w,2,1),s0);
    D(k).f=(0:2000)'*50; D(k).Hm=Hm; D(k).Hs=Hs; D(k).Hg=Hg; D(k).u=single(g(1:4e5,:)); D(k).w=single(ws); D(k).gain=gr; D(k).M=M; D(k).Q=Q; D(k).G=G; D(k).q=q; %#ok<AGROW>
    Z=[Z;table(N(k),gr,'VariableNames',{'file','CH1_over_CH2_gain_at_10kHz'})]; %#ok<AGROW>
end
writetable(T,fullfile(out,'measured_vs_simulated.csv')); writetable(Z,fullfile(out,'channel_gain_ratio.csv'));
end
function H=sp(x,c), n=numel(x); X=abs(fft(x))/n*sqrt(2); X(1)=X(1)/sqrt(2); H=X(1:c:2000*c+1); end      % 50 Hz 倍频的有效值，到 100 kHz
function [y,q]=met(H,R)
h=(0:2000)'; f=50*h; V=H(1+1); m=h>=2; p=@(k) 100*norm(H(k))/V; i=@(L,k) 100*norm(H(k)./abs(4.7+2j*pi*f(k)*L))/(V/abs(4.7+2j*pi*50*L));
q=["V1_Vrms" "Vrms" "THDv_to_100kHz_percent" "THDv_to_2kHz_percent" "group_10kHz_percent" "group_20kHz_percent" "group_30kHz_percent" "WTHD_percent" "THDi_Lm2mH_percent" "THDi_Lm1mH_percent" "THDi_Lm4mH_percent"];
y=[V R p(m) p(m&f<=2000) p(abs(f-1e4)<=1000) p(abs(f-2e4)<=1000) p(abs(f-3e4)<=1000) 100*norm(H(m)./h(m))/V i(2e-3,m) i(1e-3,m) i(4e-3,m)];
end
function draw(D,nm,N,L,d)
zh=L=="zh"; c=af('col'); if zh, tr=@(a,b) a; else, tr=@(a,b) b; end
lg={tr('示波器实测','Oscilloscope'),tr('仿真','Simulation')}; tm=tr('时间 (ms)','Time (ms)'); fq=tr('频率 (kHz)','Frequency (kHz)'); t=(0:4e5-1)'*5e-5;
for k=1:6
    x=D(k); f=x.f/1e3; br=k<5; if br, ti=tr('滤波前，','before filter, '); else, ti=tr('滤波后，','after filter, '); end
    [F,T]=af('fig',tr('12 V 空载，','12 V no load, ')+string(ti)+nm(k)+tr('：示波器实测和仿真',': oscilloscope and simulation'),2,2,[1350 780]);
    if br
        o=16; q=t>=2&t<=2.3; a=af('ax',T,tr('U 桥臂对母线负端（实测上移 16 V）','Leg U to DC negative (measured shifted up 16 V)'),tm,'V'); hh=[plot(a,t(q),x.u(q,1)+o,'Color',c(1,:),'LineWidth',1.2) plot(a,t(q),x.w(q,1),'Color',c(2,:),'LineWidth',1.2)]; xlim(a,[2 2.3]); ylim(a,[-5 32]); af('leg',a,hh,lg);
        a=af('ax',T,tr('滤波前 U-V 线电压（实测上移 30 V）','Line voltage U-V before filter (measured shifted up 30 V)'),tm,'V'); hh=[plot(a,t,x.u(:,1)-x.u(:,2)+30,'Color',c(1,:),'LineWidth',.3) plot(a,t,x.w(:,1)-x.w(:,2),'Color',c(2,:),'LineWidth',.3)]; xlim(a,[0 20]); ylim(a,[-18 48]); af('leg',a,hh,lg);
        for j=1:2
            s={tr('U 桥臂频谱（向上为实测，向下为仿真）','Leg U spectrum (up: measured, down: simulation)'),tr('滤波前 U-V 频谱（向上为实测，向下为仿真）','Line voltage spectrum (up: measured, down: simulation)')};
            a=af('ax',T,s{j},fq,tr('有效值 (V)','RMS (V)')); hh=[stem(a,f(2:end),x.Hm(2:end,j),'Marker','none','Color',c(1,:),'LineWidth',1.1) stem(a,f(2:end),-x.Hs(2:end,j),'Marker','none','Color',c(2,:),'LineWidth',1.1)]; xlim(a,[-.5 45]); y=1.12*max(x.Hm(2:end,j)); ylim(a,[-y y]); set(a,'YTickLabel',compose('%g',abs(a.YTick))); af('leg',a,hh,lg);
        end
    else
        a=af('ax',T,tr('滤波后 U-V 线电压','Line voltage U-V after filter'),tm,'V'); hh=[plot(a,t,x.u(:,1)-x.u(:,2),'Color',c(1,:),'LineWidth',1) plot(a,t,x.w(:,1)-x.w(:,2),'--','Color',c(2,:),'LineWidth',1.4)]; xlim(a,[0 20]); af('leg',a,hh,lg);
        a=af('ax',T,tr('单个通道对母线负端：共模电压很大，相减后抵消','One channel to DC negative: large common-mode part, cancels in U-V'),tm,'V'); q=t<=20; hh=[plot(a,t(q),x.u(q,1),'Color',c(1,:),'LineWidth',.3) plot(a,t(q),x.u(q,1)-x.u(q,2),'Color',[.2 .2 .2],'LineWidth',1)]; xlim(a,[0 20]); af('leg',a,hh,{tr('U 对母线负端（实测）','U to DC negative (measured)'),tr('U-V（实测）','U-V (measured)')});
        a=af('ax',T,tr('低次谐波','Low-order harmonics'),tr('谐波次数','Harmonic order'),tr('占基波 (%)','% of fundamental')); hh=bar(a,2:20,100*[x.Hm(3:21,2)/x.Hm(2,2) x.Hs(3:21,2)/x.Hs(2,2)],1,'EdgeColor','none'); for j=1:2, hh(j).FaceColor=c(j,:); end, xlim(a,[1 21]); set(a,'XTick',2:20); af('leg',a,hh,lg);
        a=af('ax',T,tr('10 kHz 附近的残余纹波','Residual ripple around 10 kHz'),fq,tr('占基波 (%)','% of fundamental')); q=f>=9.7&f<=10.3; hh=bar(a,f(q),100*[x.Hm(q,2)/x.Hm(2,2) x.Hg(q)/x.Hg(2) x.Hs(q,2)/x.Hs(2,2)],1,'EdgeColor','none'); cc=[c(1,:);.62 .75 .92;c(2,:)]; for j=1:3, hh(j).FaceColor=cc(j,:); end, af('leg',a,hh,{lg{1},tr('实测，两通道增益调成一致','Measured, channel gains matched'),lg{2}});
    end
    af('save',F,d,char("measured_"+N(k)));
end
A=reshape([D.M],11,6)'; B=reshape([D.Q],11,6)'; G=reshape([D.G],11,6)'; nn=cellstr(nm); [F,T]=af('fig',tr('12 V 空载：示波器实测和仿真（母线 11.55 V，万用表实测）','12 V no load: oscilloscope and simulation (DC bus 11.55 V, measured by multimeter)'),2,2,[1350 850]);
P={1:6,1,tr('线电压基波有效值（前 4 组滤波前，后 2 组滤波后）','Fundamental line voltage (first 4 before filter, last 2 after)'),'V','%.2f';1:4,3,tr('滤波前线电压 THD（到 100 kHz）','Line voltage THD before filter (to 100 kHz)'),'%','%.1f';1:4,9,tr('推算的电流 THD：桥臂直接接电机绕组（不经滤波）','Derived current THD: legs feed the motor winding directly (no filter)'),'%','%.2f';5:6,9,tr('推算的电流 THD：经过滤波器后接电机绕组','Derived current THD: motor winding after the filter'),'%','%.2f'};
for j=1:4, i=P{j,1}; X=[A(i,P{j,2}) B(i,P{j,2})]; a=af('ax',T,P{j,3},'',P{j,4}); hh=bar(a,X,.75,'EdgeColor','none'); lb=lg; if j>2, lb{1}=tr('由实测电压谱推算','From measured voltage'); lb{2}=tr('由仿真电压谱推算','From simulated voltage'); end
    for v=1:2, hh(v).FaceColor=c(v,:); text(a,hh(v).XEndPoints,hh(v).YEndPoints,compose([' ' P{j,5}],X(:,v)),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',8); end, set(a,'XTick',1:numel(i),'XTickLabel',nn(i)); ylim(a,[0 1.18*max(X(:))]); af('leg',a,hh,lb); end
af('save',F,d,'measured_summary');
if zh, disp(array2table([A(:,[1 3 4 8 9]) G(:,[3 9]) B(:,[1 3 4 8 9])],'RowNames',cellstr(N))); end
end
