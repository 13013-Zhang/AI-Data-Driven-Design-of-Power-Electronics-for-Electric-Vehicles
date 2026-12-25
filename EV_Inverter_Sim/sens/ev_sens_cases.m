function L = ev_sens_cases()
%EV_SENS_CASES  敏感性分析的清单。要改范围，只改这个表，再运行 ev_sens_run（每次只改一个假设，其余保持主要结果的设置）
% 每行：编号 | 图上的名字 | 物理或价格假设（见 ev_scenario） | 优化要求（覆盖 ev_opt_problem(2) 里的同名项）
w=@(a) [1500 60 a(1);4000 60 a(2);8000 60 a(3);4000 320 0;11000 120 0];
L={ 'base',     'Main result',                  struct(),           struct()
    'Tf55',     'Coolant 55 °C',                struct('dTf',-10),  struct()
    'Tf75',     'Coolant 75 °C',                struct('dTf',10),   struct()
    'Rth08',    'Thermal resistance -20%',      struct('kRth',.8),  struct()
    'Rth12',    'Thermal resistance +20%',      struct('kRth',1.2), struct()
    'Sw08',     'Switching loss -20%',          struct('kSw',.8),   struct()
    'Sw12',     'Switching loss +20%',          struct('kSw',1.2),  struct()
    'Price07',  'Module and capacitor price -30%', struct('kMod',.7,'kCap',.7),   struct()
    'Price13',  'Module and capacitor price +30%', struct('kMod',1.3,'kCap',1.3), struct()
    'SiC05',    'SiC module price -50%',        struct('kSiC',.5),  struct()
    'City',     'More city driving',            struct(),           struct('pts',w([.5 .3 .2]))
    'Highway',  'More highway driving',         struct(),           struct('pts',w([.1 .3 .6]))
    'THD4',     'THD limit 4%',                 struct(),           struct('thdMax',4)
    'THD8',     'THD limit 8%',                 struct(),           struct('thdMax',8)
    'Rip5',     'DC ripple limit 5%',           struct(),           struct('ripMax',5)
    'Rip15',    'DC ripple limit 15%',          struct(),           struct('ripMax',15)
    'Rise005',  'Voltage rise time 0.05 µs',    struct(),           struct('trMin',.05e-6)
    'Rise02',   'Voltage rise time 0.2 µs',     struct(),           struct('trMin',.2e-6)
    'Mot05',    'Motor inductance penalty x0.5',struct(),           struct('motCost',.5*3.3*150,'motVol',.5*3)
    'Mot2',     'Motor inductance penalty x2',  struct(),           struct('motCost',2*3.3*150,'motVol',2*3)
    'E0',       'SiC low-current switching loss x2', struct('kE0',2),   struct() };   % 根据文献对比追加，不在给导师的清单里
L=cell2struct(L,{'id','name','phys','req'},2);
end
