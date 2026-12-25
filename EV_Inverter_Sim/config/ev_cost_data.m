function K = ev_cost_data(dev)
%EV_COST_DATA  体积和成本的原始数据（价格均为 2026-12 查到的公开零售价，美元，未含税）
% [表] 手册；[图] 手册外形图；[价] 经销商或厂家网页；[假设] 工程假设，没有公开来源
% ---- 功率模块： nMod = 每台逆变器用几个；尺寸 长 x 宽 x 高 (mm) ----
HPD=[154.5 126.5 32];                                % HybridPACK Drive，含端子和散热针 [图]
switch dev
case 'igbt750',  K.nMod=1; K.dim=HPD;             K.price=284.29;  K.priceSrc='DigiKey，单件 FS820R08A6P2BBPSA1';
case 'sic750',   K.nMod=1; K.dim=HPD;             K.price=578.78;  K.priceSrc='Infineon 产品页标价 FS02MR08A7MA2BHPSA1（是否为单件价未能确认）';
case 'igbt1200', K.nMod=1; K.dim=HPD;             K.price=602.88;  K.priceSrc='Rochester（Findchips），单件；该型号已停产，价格偏高';
case 'sic1200',  K.nMod=1; K.dim=HPD;             K.price=767.12;  K.priceSrc='用在产的 FS02MR12A8MA2B 的 Infineon 标价代替；原型号已进入最后采购期，DigiKey 单件 2280 欧元，不代表正常价格';
case 'igbt1700', K.nMod=3; K.dim=[152 62.5 20.5]; K.price=174.62;  K.priceSrc='DigiKey（Octopart），单件 FF450R17ME4BOSA1，每台 3 个；高度 20.5 mm 为 [假设]';
case 'sic1700',  K.nMod=3; K.dim=[110 65 12.2];   K.price=3117.25; K.priceSrc='DigiKey，单件 CAB500M17HM3，每台 3 个；工业小批量产品，估计远高于车用量产价格';
otherwise, error('器件 %s 只作参考，不参与体积和成本计算',dev);
end
% ---- 母线电容：并联若干个相同的薄膜电容 ----
D=ev_devices(dev);
if D.VCES<=750      % 400 V 母线
    K.cap=struct('part','TDK B25654A5277K001','V',500,'C',270e-6,'Irms',50,'dim',[109 47 40.5],'price',64.22,'src','尺寸、电流：TDK 新闻稿 2024-10-14；价格：Mouser 单件');
elseif D.VCES<=1200 % 800 V 母线
    K.cap=struct('part','TDK B25654A9117K001','V',920,'C',110e-6,'Irms',45,'dim',[109 47 40.5],'price',47.10,'src','尺寸、电流：TDK 新闻稿 2024-10-14；价格：Mouser 单件');
else                % 1000 V 母线
    K.cap=struct('part','KEMET C4AQUEW5450A3BJ','V',1300,'C',45e-6,'Irms',34,'dim',[57.5 45 65],'price',21.07,'src','KEMET 手册 F3114（1300 V 70C / 1100 V 85C，电流为 70C）；价格：Newark，18 件起');
end
% ---- 其余部分 ----
s=ev_scenario; K.price=K.price*s.kMod; K.cap.price=K.cap.price*s.kCap; if startsWith(dev,'sic'), K.price=K.price*s.kSiC; end   % 敏感性分析用，默认不改变
K.hCooler=20;       % 水冷板厚度 mm，面积等于模块底面积 [假设]
K.hBoards=25;       % 驱动板和控制板占用高度 mm，面积等于模块底面积 [假设]
K.pack=0.6;         % 装配填充率：零件体积 / 外壳体积 [假设]
K.coolerCost=50;    % 水冷板 [假设]
K.otherCost=37+60+26+11+39;   % 控制板、驱动、母排端子、电流传感器、其他：美国能源部 EETT Roadmap 2017 表 9（100 kW，大批量，2025 目标值）
end
