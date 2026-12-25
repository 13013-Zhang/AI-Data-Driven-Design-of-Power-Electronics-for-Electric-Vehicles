function D = ev_devices(name)
%EV_DEVICES  功率器件参数库。D = ev_devices('igbt750') ；不带参数时返回全部名称。
% 标注： [表] = 手册表格典型值； [图] = 从手册典型曲线读数，约 ±5%； [假设] = 手册没有，工程假设
% 每个器件的出处见 D.source；哪款量产车使用见 D.vehicle。
names = {'igbt750','sic750','simos650','igbt1200','sic1200','igbt1700','sic1700','simos100'};
if nargin==0, D = names; return, end
D = struct('name',name,'np',1,'kv',1.35,'kvrec',0.6,'kErecI',0.6,'kRgRec',0);
switch name
case 'igbt750'
    D.type='IGBT'; D.VCES=750; D.Inom=450; D.TjMax=150;
    D.part='Infineon FS820R08A6P2 (HybridPACK Drive, 750 V/820 A)';
    D.source='Infineon datasheet V3.3, 2019-10-09';
    D.vehicle='VW ID.3 逆变器使用 Infineon 750 V/820 A HybridPACK 模块（LTEC 拆解报告），具体后缀未公开';
    D.Tj=[25 150 175]; D.I2=[450 820];
    D.V2=[1.10 1.30; 1.15 1.425; 1.15 1.50];      % VCEsat [表]，150C/820A 为插值
    D.Vd2=[1.45 1.70; 1.30 1.62; 1.25 1.60];      % VF [表]，150C/820A 为插值
    D.Iref=450; D.Vref=400;
    D.Eon=[13.5 17.5 18.0]*1e-3; D.Eoff=[23.5 29 30]*1e-3; D.Erec=[7 13 15]*1e-3;  % [表]
    D.Ig=[0 50 450 900]; D.sOn=[0 3 17.5 39.5]/17.5; D.sOff=[0 5 29 67]/29;        % [图]
    D.RgOn=2.4; D.RgOff=5.1; D.RgInt=0.7; D.kRgOn=0.82; D.kRgOff=0.33;             % k 由 E(RG) 曲线拟合 [图]
    D.RthT=0.120; D.RthD=0.175; D.Tf=65;           % 结-冷却液 [表]
    D.tdead=2e-6; D.kv=1.3; D.didt=5.0e9; D.Lmod=8e-9; D.Vg=[-8 15]; D.Qg=4.4e-6;
case 'sic750'
    D.type='MOSFET'; D.VCES=750; D.Inom=430; D.TjMax=175;
    D.part='Infineon FS02MR08A7MA2B (HybridPACK Drive G2 CoolSiC, 750 V/430 A)';
    D.source='Infineon datasheet Rev 1.00, 2025-12-15';
    D.vehicle='同级公开车规器件；未找到对应量产车的公开信息';
    D.Tj=[25 125 175]; D.Rds=[1.75 2.47 3.07]*1e-3;                 % VGS=18 V [表]
    D.Vsd=[4.57 4.13 3.96]; D.Vsd0=[2.8 2.4 2.2];                   % VSD@Iref [表]；膝点 [假设]
    D.Iref=430; D.Vref=470;
    D.Eon=[14.9 14.6 15.1]*1e-3; D.Eoff=[17.9 18.8 19.3]*1e-3; D.Erec=[0.175 0.459 0.693]*1e-3;
    D.Ig=[0 40 430 1075]; D.sOn=[0 2 15 40]/15; D.sOff=[0 1 19.3 62]/19.3;         % [图]
    D.RgOn=11; D.RgOff=10; D.RgInt=0.88; D.kRgOn=1.0; D.kRgOff=0.85;
    D.RthT=0.139; D.RthD=0.139; D.Tf=65;
    D.tdead=0.5e-6; D.didt=4.7e9; D.Lmod=8e-9; D.Vg=[-5 18]; D.Qg=0.89e-6;
case 'simos650'
    D.type='MOSFET'; D.VCES=650; D.Inom=61; D.TjMax=150;
    D.part='Infineon IPW65R022CFD7A x10 并联 (CoolMOS CFD7A, 650 V/22 mOhm)';
    D.source='Infineon datasheet Rev 2.1, 2021-11-22';
    D.vehicle='仅作参考：该器件面向车载充电机/DC-DC，手册没有给硬开关损耗，不用于主驱';
    D.np=10; D.Tj=[25 150]; D.Rds=[18 40]*1e-3;                     % [表]
    D.Vsd=[1.1 1.0]; D.Vsd0=[0.75 0.6];                             % 25C [表]，150C [假设]
    D.Iref=58.2; D.Vref=400;
    % 手册无 Eon/Eoff： Eon=0.5*V*I*(tr+tfv)+Eoss, Eoff=0.5*V*I*(trv+tf)，电压转换时间取 20 ns [假设]
    % 硬换流 Qrr 按手册 2 uC(100 A/us) 的 5 倍估算 [假设]；Erec=V*Qrr/4，其余计入 Eon
    q=2e-6*5; D.Eon=[1 1]*(0.5*400*58.2*(19+20)*1e-9+29.5e-6+0.75*400*q); D.Eoff=[1 1]*(0.5*400*58.2*(20+6)*1e-9); D.Erec=[1 1]*0.25*400*q;
    D.Ig=[0 58.2 200]; D.sOn=[0.3 1 2.6]; D.sOff=[0 1 3.4];
    D.RgOn=1.8; D.RgOff=1.8; D.RgInt=2.7; D.kRgOn=0.7; D.kRgOff=0.7;
    D.RthT=0.28+0.35; D.RthD=0.28+0.35; D.Tf=65;                    % 0.28 [表]，导热垫+水冷板 0.35 [假设]
    D.tdead=0.5e-6; D.didt=2e9; D.Lmod=15e-9; D.Vg=[0 13]; D.Qg=234e-9;
case 'igbt1200'
    D.type='IGBT'; D.VCES=1200; D.Inom=250; D.TjMax=150;
    D.part='Infineon FS380R12A6T4B (HybridPACK Drive, 1200 V/380 A)';
    D.source='Infineon datasheet V3.1, 2019-09-10';
    D.vehicle='同级公开车规器件；800 V 量产车以 SiC 为主，本器件作 Si IGBT 对照';
    D.Tj=[25 125 150]; D.I2=[250 380];
    D.V2=[1.60 1.95; 1.85 2.31; 1.90 2.40]; D.Vd2=[1.60 1.85; 1.55 1.81; 1.55 1.80];  % 125C/380A 为插值
    D.Iref=250; D.Vref=600;
    D.Eon=[19 26.5 29]*1e-3; D.Eoff=[18.5 28 31]*1e-3; D.Erec=[10 17.5 19.5]*1e-3;
    D.Ig=[0 50 250 400 600]; D.sOn=[0 6 29 72 160]/29; D.sOff=[0 8 31 46 66]/31;
    D.RgOn=2.2; D.RgOff=2.2; D.RgInt=2.5; D.kRgOn=0.61; D.kRgOff=0.08;
    D.RthT=0.100; D.RthD=0.140; D.Tf=65;
    D.tdead=2e-6; D.kv=1.3; D.didt=3.8e9; D.Lmod=8e-9; D.Vg=[-8 15]; D.Qg=1.75e-6;
case 'sic1200'
    D.type='MOSFET'; D.VCES=1200; D.Inom=400; D.TjMax=150;
    D.part='Infineon FS03MR12A6MA1B (HybridPACK Drive CoolSiC, 1200 V/400 A)';
    D.source='Infineon datasheet Rev 1.00, 2021-03-23';
    D.vehicle='Hyundai E-GMP（Ioniq 5）使用 1200 V HybridPACK Drive CoolSiC（Infineon 2021-05 新闻稿），具体型号未公开';
    D.Tj=[25 125 150]; D.Rds=[2.75 4.00 4.55]*1e-3;
    D.Vsd=[4.42 4.22 4.16]; D.Vsd0=[3.2 3.0 2.95];                  % 25C 膝点 [图]，其余 [假设]
    D.Iref=400; D.Vref=600;
    D.Eon=[19.48 19.85 20.16]*1e-3; D.Eoff=[17.61 17.95 18.21]*1e-3; D.Erec=[1.4 4.1 4.7]*1e-3;
    D.Ig=[0 50 400 800]; D.sOn=[0 3.2 20.16 37.5]/20.16; D.sOff=[0 1 18.2 45]/18.2;
    D.RgOn=5.1; D.RgOff=5.1; D.RgInt=0.23; D.kRgOn=1.0; D.kRgOff=0.75;
    D.RthT=0.100; D.RthD=0.100; D.Tf=65;
    D.tdead=0.5e-6; D.didt=4.6e9; D.Lmod=8e-9; D.Vg=[-5 15]; D.Qg=1.32e-6;
case 'igbt1700'
    D.type='IGBT'; D.VCES=1700; D.Inom=450; D.TjMax=150;
    D.part='Infineon FF450R17ME4 (EconoDUAL 3, 1700 V/450 A)';
    D.source='Infineon datasheet Rev 1.00, 2025-05-28';
    D.vehicle='工业级模块（非车规）；没有公开的 1000 V 级车规 IGBT 主驱模块可用，作 Si IGBT 对照';
    D.Tj=[25 125 150]; D.I2=[450 900];
    D.V2=[1.95 2.83; 2.35 3.60; 2.45 3.90]; D.Vd2=[1.80 2.33; 1.90 2.62; 1.95 2.70];  % 450 A [表]，900 A [图]
    D.Iref=450; D.Vref=900;
    D.Eon=[105 135 145]*1e-3; D.Eoff=[98 155 170]*1e-3; D.Erec=[60 110 125]*1e-3;
    D.Ig=[0 50 450 900]; D.sOn=[0 22 145 470]/145; D.sOff=[0 22 170 330]/170; D.kErecI=0.47;
    D.RgOn=3.3; D.RgOff=3.3; D.RgInt=1.7; D.kRgOn=0.66; D.kRgOff=0.07;
    D.RthT=0.060+0.029+0.03; D.RthD=0.100+0.048+0.05; D.Tf=65;      % 结-壳-散热器 [表]，水冷板部分 [假设]
    D.tdead=3e-6; D.kv=1.3; D.didt=3.9e9; D.Lmod=20e-9; D.Vg=[-15 15]; D.Qg=4.6e-6;
case 'sic1700'
    D.type='MOSFET'; D.VCES=1700; D.Inom=500; D.TjMax=175;
    D.part='Wolfspeed CAB500M17HM3 (HM3, 1700 V/500 A)';
    D.source='Wolfspeed datasheet Rev 4, Sept 2025';
    D.vehicle='替代件：BYD Super e-Platform（1000 V）使用自研 1500 V SiC 芯片，无公开手册，故用 1700 V 公开器件代替';
    D.Tj=[25 175]; D.Rds=[2.16 4.62]*1e-3+0.116e-3;                 % 芯片 [表] + 封装电阻平均 [表]
    D.Vsd=[5.5 4.8]; D.Vsd0=[3.2 2.7];                              % 膝点 [图]
    D.Iref=500; D.Vref=900;
    D.Eon=[25 32.5]*1e-3; D.Eoff=[15.4 15.6]*1e-3; D.Erec=[0.6 6.3]*1e-3;
    D.Ig=[0 50 500 1000]; D.sOn=[0 4.5 25 53.5]/25; D.sOff=[0 0.5 15.4 37.5]/15.4;
    D.RgOn=1.5; D.RgOff=1.5; D.RgInt=0.93; D.kRgOn=0.72; D.kRgOff=0.75;
    D.RthT=0.070+0.05; D.RthD=0.070+0.05; D.Tf=65;                  % 0.070 结-壳 [表]，导热脂+水冷板 0.05 [假设]
    D.tdead=0.5e-6; D.didt=13e9; D.Lmod=4.9e-9; D.Vg=[-4 15]; D.Qg=1.992e-6;
case 'simos100'
    D.type='MOSFET'; D.VCES=100; D.Inom=300; D.TjMax=175;
    D.part='Infineon IAUT300N10S5N015 (OptiMOS 5, 100 V/1.5 mOhm)';
    D.source='Infineon datasheet Rev 1.2, 2025-02-19';
    D.vehicle='48 V 低压对照（便于以后与自制 PCB 比较），不是高压主驱器件';
    D.Tj=[25 150]; D.Rds=[1.3 1.3*1.75]*1e-3;                       % 25C [表]，150C 系数 1.75 [假设]
    D.Vsd=[0.9 0.75]; D.Vsd0=[0.7 0.55];                            % 25C@100A [表]，其余 [假设]
    D.Iref=100; D.Vref=50;
    % 手册无 Eon/Eoff：由 tr、tf、Coss、Qrr 估算，电压转换时间取 15 ns [假设]
    D.Eon=[1 1]*(0.5*50*100*(15+15)*1e-9+0.5*1920e-12*50^2+0.75*50*220e-9); D.Eoff=[1 1]*(0.5*50*100*(48+15)*1e-9); D.Erec=[1 1]*0.25*50*220e-9;
    D.Ig=[0 100 300]; D.sOn=[0.2 1 2.8]; D.sOff=[0 1 3.2];
    D.RgOn=3.5; D.RgOff=3.5; D.RgInt=1.0; D.kRgOn=0.7; D.kRgOff=0.7;
    D.RthT=0.4+1.5; D.RthD=0.4+1.5; D.Tf=40;                        % 0.4 结-壳 [表]，PCB 到散热器 1.5 与 40C [假设]
    D.tdead=0.3e-6; D.didt=2e9; D.Lmod=5e-9; D.Vg=[0 10]; D.Qg=166e-9;
otherwise
    error('未知器件 %s，可选：%s',name,strjoin(names,', '));
end
D.isMos = strcmp(D.type,'MOSFET');
s=ev_scenario; D.Tf=D.Tf+s.dTf; D.RthT=D.RthT*s.kRth; D.RthD=D.RthD*s.kRth; D.Eon=D.Eon*s.kSw; D.Eoff=D.Eoff*s.kSw; D.Erec=D.Erec*s.kSw;
D.E0=0; D.E0b=0; [k,j]=ismember(name,{'sic750','sic1200','sic1700'}); if k, e=[2*1.71e-9*470^2 2*1.86e-9*600^2 2*1.5e-9*sqrt(1200/900)*900^2]; D.E0b=e(j); D.E0=s.kE0*e(j); end   % 0 A 时的开通能量 (J)，由手册 Coss 估算，见 literature_check
end
