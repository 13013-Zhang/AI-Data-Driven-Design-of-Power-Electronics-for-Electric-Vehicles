function pcb_study(only)
%PCB_STUDY  跑全部 12 V、24 V、48 V 工况，每完成一个就写入 results/pcb_cases.csv，波形存 results/wave_*.mat。可以中断后重跑，已完成的会跳过。
here=fileparts(mfilename('fullpath')); d=fullfile(here,'results'); if ~isfolder(d), mkdir(d); end, f=fullfile(d,'pcb_cases.csv');
NL=1e6;   % 空载用 1 Mohm 表示万用表和示波器
% 列：编号、母线电压、调制度、调制方式、每相负载电阻（0 = GM4108H 电机）、输出频率、轴上负载转矩 Nm
m24=@(f) 0.14+0.0098*f;                      % 单片机程序 inverter.h 里 24 V 用的电机调制度
C={'V1',11.56,0.4,'SPWM',NL,50,0;'V2',11.57,1,'SVPWM',NL,50,0;'V3',23.12,0.4,'SPWM',NL,50,0;'V4',23.17,1,'SVPWM',NL,50,0; ...
   'G1',24,m24(30),'SVPWM',0,30,0;'G2',48,m24(30),'SVPWM',0,30,0;'G3',48,m24(30)/2,'SVPWM',0,30,0;'N1',48,0.4,'SPWM',NL,50,0;'N2',48,1,'SVPWM',NL,50,0; ...
   'G4',24,m24(30),'SVPWM',0,30,0.03;'G5',48,m24(30)/2,'SVPWM',0,30,0.03;'G8',48,0.32,'SVPWM',0,30,0.147;'R1',48,1,'SVPWM',4.7,50,0;'R2',48,0.5,'SVPWM',330,50,0; ...
   'G6',24,m24(10),'SVPWM',0,10,0;'G7',48,m24(10)/2,'SVPWM',0,10,0};
if nargin, C=C(ismember(C(:,1),only),:); end
for k=1:size(C,1)
    if isfile(f), Z=readtable(f,'TextType','string'); if any(Z.id==C{k,1}), continue, end, else, Z=table; end
    mot=C{k,5}==0; loaded=C{k,5}<100; Tj=25;
    if loaded && ~mot, I=C{k,3}*C{k,2}/2/sqrt(2)/(C{k,5}+0.5); for j=1:30, Q=pcb_case('Tj',Tj); Tj=min(25+62*(I^2*Q.Rds/2+0.1*C{k,2}/48*I/3),175); end, end   % 无散热片，RthJA = 62 K/W [手册]，环境 25 C
    P=pcb_case('Vdc',C{k,2},'M',C{k,3},'mod',C{k,4},'Rload',C{k,5},'f1',C{k,6},'motor',double(mot),'TL',C{k,7},'Tj',Tj,'nSettle',0.1+0.4*~loaded);
    [R,y]=pcb_run(P); T=[table(string(C{k,1}),C{k,2},C{k,3},string(C{k,4}),C{k,5},C{k,6},C{k,7},'VariableNames',{'id','Vdc','M','mod','Rload','fout','TL'}) struct2table(R)]; Z=[Z;T]; writetable(Z,f);
    [t,i]=unique(y.t); g=(P.Tstop-P.nMeas/P.f1:1e-6:P.Tstop)'; w=single(interp1(t,y.v(i,:),g)); g=g-g(1); save(fullfile(d,['wave_' C{k,1} '.mat']),'g','w'); clear y t w
    fprintf('%s done %.0f s\n',C{k,1},R.wall);
end
end
