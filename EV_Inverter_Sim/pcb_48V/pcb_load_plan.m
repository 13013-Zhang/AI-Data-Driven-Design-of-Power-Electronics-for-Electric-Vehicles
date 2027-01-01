function pcb_load_plan()
%PCB_LOAD_PLAN  带负载测电流 THD 之前，先算出每一步的正常值。结果存到 results_load（不动 results 和 results_3V）。可以中断后重跑。
% 第 1 组：三只 4.7 ohm 电阻接成星形；第 2 组：电机每相串一只 4.7 ohm（同一批电阻），用单片机 MOTOR 模式的调制度。
% 电流 THD 用和实测相同的规则算：取 2 个基波周期，只留 50 Hz（或 f1）倍频，去掉零序谱线。见 load_thd.m
here=fileparts(mfilename('fullpath')); d=fullfile(here,'results_load'); if ~isfolder(d), mkdir(d); end, f=fullfile(d,'cases_load.csv'); mf=@(x) 0.14+0.0098*x;
C={}; M=@(n,V,m,t) {sprintf('%s_r4p7_%s%03d',n,t,round(100*m)),V,m,t,4.7,50,2e-3}; W=@(n,V,F,L) {sprintf('%s_mot_Rs4p7_%dHz_L%dmH',n,F,round(1e3*L)),V,mf(F),'SVPWM',0,F,L};
for m=[.2 .4 .6 .8 1], C=[C;M('12V',11.55,m,'SVPWM')]; end %#ok<AGROW>
C=[C;M('12V',11.55,.4,'SPWM');M('12V',11.55,.9,'SPWM');M('24V',23.1,.2,'SVPWM');M('24V',23.1,.4,'SVPWM');M('24V',23.1,1,'SVPWM');W('12V',11.55,10,2e-3);W('24V',23.1,20,2e-3);W('24V',23.1,20,1e-3);W('24V',23.1,20,4e-3);M('24V',23.1,.6,'SVPWM');M('24V',23.1,.8,'SVPWM')];
for k=1:size(C,1)
    id=C{k,1}; if isfile(f), Z=readtable(f,'TextType','string'); if any(Z.id==id), continue, end, else, Z=table; end
    mot=C{k,5}==0; a={'Vdc',C{k,2},'M',C{k,3},'mod',C{k,4},'f1',C{k,6},'nSettle',1}; if mot, a=[a {'motor',1,'TL',0,'Rm',4.7+4.7,'Lm',C{k,7},'lam',0.0121,'I0',0.037,'nSettle',.2}]; else, a=[a {'Rload',C{k,5}}]; end %#ok<AGROW>
    try, P=pcb_case(a{:}); catch e, fprintf('%s 没有稳态：%s\n',id,e.message); continue, end
    [R,y]=pcb_run(P); [t,i]=unique(y.t); h=5e-7; n=round(1/P.f1/h); g=P.Tstop-1/P.f1+(0:n-1)'*h; v=interp1(t,y.v(i,:),g);      % 列 7:9 相电压（对负载中点），10:12 相电流
    [S,H]=load_thd(v(:,10),h,P.f1,1); w=single(v(:,[1:3 7:12])); save(fullfile(d,['wave_' id '.mat']),'w','h','P');
    Z=[Z;table(string(id),C{k,2},C{k,3},string(C{k,4}),C{k,5},C{k,6},1e3*C{k,7},R.Io,R.IoPk,R.Idc,R.Pin,R.Pmos,S.THD2k,S.THD30k,100*H(5)/H(1),100*H(7)/H(1),100*H(11)/H(1),100*H(13)/H(1),R.Vll1,R.PL,'VariableNames', ...
        {'id','Vdc','M','mod','Rload','f1','Lm_mH','Irms','Ipk','Idc','Pin','Pmos','THDi_2kHz','THDi_30kHz','h5','h7','h11','h13','Vll1','P_L_total'})]; writetable(Z,f); fprintf('%s I=%.3f Idc=%.3f THD2k=%.2f THD30k=%.2f\n',id,R.Io,R.Idc,S.THD2k,S.THD30k); %#ok<AGROW>
end
end
