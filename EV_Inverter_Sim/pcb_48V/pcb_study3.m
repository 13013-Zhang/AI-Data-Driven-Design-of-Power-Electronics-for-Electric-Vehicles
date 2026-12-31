function pcb_study3()
%PCB_STUDY3  12 V、24 V、48 V 三种母线电压下跑同一组工况，结果存到 results_3V（和 results 分开）。可以中断后重跑，已完成的会跳过。
% 12 V 和 24 V 用实测母线值 11.57 V、23.13 V；48 V 没有实测，用 48 V。电机线间电阻用实测的 9.4 ohm，磁链和摩擦由 12 V 闭环实测反推。
% 空载工况另外按 0.1 us 保存桥臂电压和频谱（scope_*.mat、spectrum_*.csv），用来和示波器数据比较。
here=fileparts(mfilename('fullpath')); d=fullfile(here,'results_3V'); if ~isfolder(d), mkdir(d); end, f=fullfile(d,'cases_3V.csv'); NL=1e6; mf=@(x) 0.14+0.0098*x;   % 单片机的开环电机调制度
N={'12V',11.57;'24V',23.13;'48V',48}; C={};
for v=1:3, n=N{v,1}; V=N{v,2};           % 列：编号、母线、调制度、调制方式、负载（0 = 电机）、频率、轴上转矩
    C=[C;{[n '_nl_SPWM040'],V,.4,'SPWM',NL,50,0;[n '_nl_SPWM090'],V,.9,'SPWM',NL,50,0;[n '_nl_SVPWM040'],V,.4,'SVPWM',NL,50,0;[n '_nl_SVPWM100'],V,1,'SVPWM',NL,50,0; ...
        [n '_r4p7_SVPWM100'],V,1,'SVPWM',4.7,50,0;[n '_r330_SVPWM050'],V,.5,'SVPWM',330,50,0;[n '_mot_20Hz'],V,mf(20),'SVPWM',0,20,0;[n '_mot_10Hz'],V,mf(10),'SVPWM',0,10,0}]; %#ok<AGROW>
end
C=[C;{'24V_nl_MOTOR30Hz',23.1,mf(30),'SVPWM',NL,30,0;'24V_mot_30Hz',23.13,mf(30),'SVPWM',0,30,0;'48V_mot_30Hz',48,mf(30),'SVPWM',0,30,0;'48V_mot_30Hz_half',48,mf(30)/2,'SVPWM',0,30,0;'12V_mot_5Hz',11.57,mf(5),'SVPWM',0,5,0}];
C=C([1:3 4 9:12 17:20 7 8 15 16 23 24 26:28 5 13 21 6 14 22 25 29],:); lam=0.0121; I0=0.037;   % 电机磁链和空载电流：由 12 V 闭环实测的 M 反推
for k=1:size(C,1)
    id=C{k,1}; if isfile(f), Z=readtable(f,'TextType','string'); if any(Z.id==id), continue, end, else, Z=table; end
    mot=C{k,5}==0; nl=C{k,5}>1e5; Tj=25; if C{k,5}<100&&~mot, I=C{k,3}*C{k,2}/2/sqrt(2)/(C{k,5}+0.5); for j=1:30, Q=pcb_case('Tj',Tj); Tj=min(25+62*(I^2*Q.Rds/2+0.1*C{k,2}/48*I/3),175); end, end
    ns=.1; if nl, ns=1; end, if ~mot&&~nl, ns=1; end
    try, P=pcb_case('Vdc',C{k,2},'M',C{k,3},'mod',C{k,4},'Rload',C{k,5},'f1',C{k,6},'motor',double(mot),'TL',C{k,7},'Tj',Tj,'nSettle',ns,'lam',lam,'I0',I0);
    catch e, fprintf('%s 没有稳态：%s\n',id,e.message); continue, end
    [R,y]=pcb_run(P); [t,i]=unique(y.t); v=y.v(i,:); t0=P.Tstop-P.nMeas/P.f1;
    if nl, S=spec(t,v,t0,P); save(fullfile(d,['scope_' id '.mat']),'-struct','S'); writetable(S.H,fullfile(d,['spectrum_' id '.csv'])); R.VabRms=S.VabRms; R.Vab1=S.Vab1; R.THDab=S.THDab; else, R.VabRms=NaN; R.Vab1=NaN; R.THDab=NaN; end
    g=(t0:1e-6:P.Tstop)'; w=single(interp1(t,v,g)); g=g-g(1); save(fullfile(d,['wave_' id '.mat']),'g','w'); clear y v w
    Z=[Z;[table(string(id),C{k,2},C{k,3},string(C{k,4}),C{k,5},C{k,6},C{k,7},'VariableNames',{'id','Vdc','M','mod','Rload','fout','TL'}) struct2table(R)]]; writetable(Z,f); fprintf('%s %.0f s\n',id,R.wall); %#ok<AGROW>
end
end
function S=spec(t,v,t0,P)
% 一个基波周期，0.1 us 取样。列：U、V、W 桥臂对母线负端电压；滤波后三相电压。频谱为有效值
h=1e-7; n=round(1/P.f1/h); g=t0+(0:n-1)'*h; S.t=g-t0; S.leg=single(interp1(t,v(:,1:3),g)); S.out=single(interp1(t,v(:,7:9),g)); S.Vdc=P.Vdc; S.M=P.M; S.f1=P.f1; S.modid=P.modid;
u=double([S.leg(:,1) S.leg(:,1)-S.leg(:,2) S.out(:,1)-S.out(:,2)]); X=abs(fft(u))/n*sqrt(2); X(1,:)=X(1,:)/sqrt(2); m=round(1e5/P.f1)+1; X=X(1:m,:);
S.H=table((0:m-1)'*P.f1,X(:,1),X(:,2),X(:,3),'VariableNames',{'freq_Hz','legU_Vrms','lineUV_before_filter_Vrms','lineUV_after_filter_Vrms'});
S.VabRms=rms(u(:,2)); S.Vab1=X(2,2); S.THDab=100*sqrt(S.VabRms^2-S.Vab1^2)/S.Vab1;
end
