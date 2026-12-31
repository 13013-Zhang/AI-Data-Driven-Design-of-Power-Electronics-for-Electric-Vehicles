function s = af_en(s)
%AF_EN  把图里的中文文字换成英文，供 af('save',...) 存英文版时使用；没有对应英文的会原样留下并提示。
%  s 可以是 char、string 或 cell。只换文字，不改数据。新图有新的中文时，在下面的表里加一行。
persistent R P
if isempty(P), [R,P]=dict; end
if iscell(s), s=cellfun(@af_en,s,'UniformOutput',false); return, end
if isstring(s)&&~isscalar(s), for k=1:numel(s), s(k)=af_en(s(k)); end, return, end
if ~(ischar(s)||isstring(s)), return, end
if ischar(s)&&size(s,1)>1, s=char(af_en(cellstr(s))); return, end
t=char(s); if isempty(t)||all(t<8192|t==8486), return, end      % 没有中文
z=t; first=z(find(~isspace(z),1)); 
for k=1:size(R,1), z=regexprep(z,R{k,1},R{k,2}); end
for k=1:size(P,1), z=strrep(z,P{k,1},P{k,2}); end
z=regexprep(z,'\s*（',' ('); z=strrep(z,'）',')'); z=regexprep(z,'\)(?=[A-Za-z0-9])',') '); q={'，',', ';'、',', ';'：',': ';'；','; ';'。','. '}; for k=1:5, z=strrep(z,q{k,1},q{k,2}); end
z=regexprep(z,'(?<=\S) {2,3}(?=\S)','  '); z=strtrim(z); if ~isempty(z)&&(first>=19968||~isempty(regexp(z,'^(phases?|legs?|total) ','once'))), z(1)=upper(z(1)); end
if any(z>=19968&z<=40959), fprintf(2,'未翻译: %s  ->  %s\n',t,z); end
if isstring(s), s=string(z); else, s=z; end
end
function [R,P]=dict()
R={'^有 (\d+) 个点超出坐标范围$','$1 points lie outside the axis range'
 '^(\d+) 种器件','$1 devices'
 '^仿真数据集：(\d+) 个有效设计的分布（箱体为中间 50%，横线为中位数）$','Simulation data set: $1 valid designs (box = middle 50%, line = median)'
 '^模型 A 和模型 B：(\d+) 个相同工况（一致只说明程序正确，不等于和实物一致）$','Model A and Model B: $1 identical cases (agreement checks the programs, not the real hardware)'
 '^找出不合格设计（测试数据里共 (\d+) 个）$','Finding designs that break a limit ($1 in the test data)'
 '^优化选出的 (\d+) 个设计：AI 预测和重新仿真$','$1 designs chosen by the optimiser: AI prediction and new simulation'
 '^重新仿真后合格的 (\d+) 个优化设计$','$1 optimised designs that pass after new simulation'
 '^最大差 ','largest difference '
 'S 点对地电压，放大 3 个开关周期（从 ([\d.]+) ms 起，三相上下错开画）','S-node voltage to ground, 3 switching periods (from $1 ms, phases offset)'
 '轴上 ([\d.e-]+) Nm','shaft load $1 Nm'
 '([\d.]+) \\Omega 电阻','$1 \\Omega resistor'
 '，基波 (\d+) Hz',', fundamental $1 Hz'};
P={ % ---- 高压波形 ----
'三相相电流','three-phase currents';'三相相电压','three-phase phase voltages';'三相线电压','three line voltages';'（按开关周期取平均）',' (averaged over each switching period)'
'U 相相电压','phase U voltage';'线电压 U-V','line voltage U-V';'桥臂对母线负端电压，放大 3 个开关周期（上下错开画）','leg voltages to DC negative, 3 switching periods (offset)';'桥臂对母线负端电压，1 个基波周期（上下错开画）','leg voltages to DC negative, 1 fundamental period (offset)'
'母线电压 - 平均值 (V)','DC bus voltage - mean (V)';'母线电压','DC bus voltage';'峰峰值','peak-to-peak';'（平均 ',' (mean ';'，平均 ',', mean ';'电机转矩','motor torque';'三相输出功率','three-phase output power'
'U 相电流频谱','phase U current spectrum';'线电压 U-V 频谱','line voltage U-V spectrum';'基波为 100%，超出上边界','fundamental = 100%, off scale';'占基波 %','% of fundamental';'时间（基波周期数）','time (fundamental periods)';'时间','time';'频率','frequency'
'开关波形和平均值','switching and average';'开关波形','switching waveform';'平均值','average';'效率','efficiency';'电流 THD','current THD';'总损耗','total loss';'晶体管结温','transistor junction temperature'
'模型 A（纯 Simulink）和模型 B（Simscape）的同一工况','same case in Model A (Simulink only) and Model B (Simscape)';'模型 A（纯 Simulink）和模型 B（Simscape）','Model A (Simulink only) and Model B (Simscape)';'模型 A','Model A';'模型 B','Model B'
'两个模型的 U 相电流差（B - A）','phase U current difference (B - A)';'两个模型的电流差','current difference between the models';'平均损耗分解','average loss breakdown';'晶体管导通','transistor conduction';'二极管导通','diode conduction';'开通和关断','turn-on and turn-off';'反向恢复','reverse recovery'
'RL 负载','RL load';'自选工况对比','selected cases';'5 种调制方式','5 modulation methods';'7 种高压器件','7 high-voltage devices';'3 种工况','3 operating conditions';'6 种开关频率','6 switching frequencies';'三相图中蓝 U、橙 V、绿 W','three-phase plots: blue U, orange V, green W'
'相电压','phase voltage';'相电流','phase current';'母线波动，','DC bus ripple, ';'U 相电流','phase U current';'：频谱',': spectrum'
'在不同运行条件下','under different operating conditions';'六步方波','six-step';'轻载','light load';'高速','high speed';'开关频率','switching frequency';'基准','baseline';'U 相桥臂电压','phase U leg voltage'
 % ---- 数据图 ----
'400 V Si MOS（参考）','400 V Si MOS (reference)';'电机 4000 rpm','motor, 4000 rpm';'电机 10000 rpm','motor, 10000 rpm';'逆变器损耗占输出功率的百分比（10 kHz，模型 A）','Inverter loss as a percentage of output power (10 kHz, Model A)';'相电流 THD','phase current THD';'无结果','no result'
'各器件的损耗组成和结温','loss breakdown and junction temperature of each device';'损耗组成','loss breakdown';'稳态结温（仿真，没有实测）','steady-state junction temperature (simulated, not measured)';'开通','turn-on';'关断','turn-off';'晶体管','transistor';'二极管','diode'
'开关频率的影响（SVPWM，4000 rpm，150 Nm；空心点为结温超限）','Effect of switching frequency (SVPWM, 4000 rpm, 150 Nm; hollow = junction temperature above limit)'
'晶体管结温（250 °C 为计算上限）','transistor junction temperature (250 °C is the calculation limit)';'母线电容纹波电流','DC-link capacitor ripple current'
'数据集里每个设计的效率（横轴转速，纵轴转矩；开关频率和调制方式各不相同）','Efficiency of every design in the data set (switching frequency and modulation differ between points)';'转速 (rpm)','speed (rpm)';'转矩 (Nm)','torque (Nm)';'效率 (%)，低于 94% 按最浅色画','efficiency (%), below 94% shown in the lightest colour'
'3000 个设计中不合格的数量和原因','Rejected designs among the 3000, by reason';'设计数（每种器件共 500 个）','number of designs (500 for each device)';'只有结温超限','temperature only';'只有电容过载','capacitor current only';'两者都超','both limits';'没有可行工作点','no valid operating point'
'神经网络','ANN';'高斯过程','GPR';'随机森林','random forest';'线性回归','linear regression';'二极管结温','diode junction temperature';'电容电流','capacitor current';'母线波动','DC bus ripple';'四种预测模型在 447 个测试设计上的表现','Performance of four prediction models on 447 test designs';'相对误差的中位数（对数坐标）','median relative error (log scale)';'找出','found';'漏掉','missed';'误报','false alarm'
'平均效率 (%)','average efficiency (%)';'最高结温 (°C)','highest junction temperature (°C)';'电容电流占额定值 (%)','capacitor current (% of rating)';'最大 THD (%)','highest THD (%)';'AI 预测','AI prediction';'重新仿真','new simulation';'限值 5%','limit 5%'
'成本，含电机电感加大的代价 (美元)','cost, including the larger motor inductance (USD)';'体积，含电机电感加大的代价 (L)','volume, including the larger motor inductance (L)'
'每次改变一个假设后，各器件最便宜的合格设计（没有点表示该器件没有选出合格设计）','Cheapest valid design of each device after changing one assumption (no marker = no valid design found)'
'主要结果','main result';'冷却液 ','coolant ';'热阻 ','thermal resistance ';'SiC 小电流开关损耗 ×2','SiC low-current switching loss ×2';'开关损耗 ','switching loss ';'模块和电容价格 ','module and capacitor price ';'SiC 模块价格 ','SiC module price ';'市区驾驶更多','more city driving';'高速驾驶更多','more motorway driving';'THD 限值 ','THD limit ';'母线波动限值 ','DC bus ripple limit ';'电压上升时间 ','voltage rise time ';'电机电感代价 ','motor inductance penalty '
'补上 SiC 小电流开关损耗前后的效率变化','Efficiency change after adding the SiC low-current switching loss';'输出功率 (kW)','output power (kW)';'效率变化（百分点）','efficiency change (percentage points)';'700 V SiC 逆变器总损耗：论文实测和本项目模型','Total loss of a 700 V SiC inverter: published measurement and this model';'相电流有效值 (A)','RMS phase current (A)';'论文实测','measured (paper)';'模型，补之前','model, before';'模型，现在','model, now';'论文用的模块和本项目不同，只比较小电流时的趋势','The paper uses a different module; compare only the low-current trend'
'，加入失败设计',', with failed designs';'，原来',', original';'百分点','percentage points';'把失败设计加入训练前后，原测试数据上的平均误差','Mean error on the original test data, before and after adding the failed designs to the training data'
 % ---- 自制板 ----
'程序不改','same program';'调制度减半','half M';'减半','half M';'现在的程序','present program';'直接 50 Hz 启动','direct start at 50 Hz';'每秒 2 Hz 升到 50 Hz','ramp 2 Hz/s to 50 Hz';'开关','switching';'个','count';'电容电流 (A)','capacitor current (A)';'相电流 (A)','phase current (A)';'线电压 (V)','line voltage (V)';'相电压 (V)','phase voltage (V)';'电机转矩 (Nm)','motor torque (Nm)';'三相输出功率 (kW)','three-phase output power (kW)';'线电压','line voltage'
'仿真波形','Simulated waveforms';'滤波前线电压 S_U - S_V','line voltage before filter, S_U - S_V';'滤波后输出线电压','output line voltage after filter';'滤波后输出相电压（对负载中点）','output phase voltage after filter (to load neutral)';'负载相电流','load phase current';'空载，负载电流为零：这里画电感电流','no load, load current is zero: inductor current shown';'GM4108H 电机','GM4108H motor';'空载','no load'
'空载输出线电压：实测和仿真','No-load output line voltage: measured and simulated';'线电压有效值','RMS line voltage';'PCB 实测（从示波器截图读点）','PCB measured (read from oscilloscope screenshot)';'PCB 实测','PCB measured';'仿真相对实测的偏差','simulation error relative to measurement'
'S 点开关边沿，24 V、10% 占空比：实测和仿真（按过 12 V 的时刻对齐）','S-node switching edges, 24 V, 10% duty: measured and simulated (aligned at the 12 V crossing)';'V、W 相下管一直导通','phases V, W: low side always on';'V、W 相全关','phases V, W off';'三相同一占空比','same duty in all phases';'上升沿','rising edge';'下降沿','falling edge'
'24 V 和 48 V 带载工况（仿真，损耗没有实测）','Loaded cases at 24 V and 48 V (simulated; losses not measured)';'MOS 管损耗：导通和开关','MOSFET loss: conduction and switching';'导通、体二极管等','conduction, body diode, etc.';'输出线电压和理想值之比','output line voltage relative to ideal';'负载相电流峰值','peak load phase current';'电机铜损（每相 4.7 \Omega，按实测线间 9.4 \Omega）','motor copper loss (4.7 \Omega per phase, from the measured 9.4 \Omega line to line)'
'24 V 电机空转','24 V motor, no load';'48 V 程序不改','48 V, same program';'48 V 减半','48 V, half M';'24 V 电机','24 V motor';'48 V 电机','48 V motor'
'GM4108H 按程序启动：转速、电流和铜损（平均值仿真，没有实测）','GM4108H start-up with the board program: speed, current and copper loss (averaged simulation, not measured)';'：电频率',': electrical frequency';'转子电频率','rotor electrical frequency';'转子','rotor';'程序给定','program command';'电流幅值','current amplitude';'电机铜损（0.5 s 平均）','motor copper loss (0.5 s mean)'
'单桥臂详细模型算出的开关损耗（仿真，没有实测）','Switching loss from the detailed single-leg model (simulated, not measured)';'开通损耗','turn-on loss';'关断损耗','turn-off loss';'电流 (A)','current (A)'
'滤波后空载线电压：实测和仿真（仿真没有用实测校准）','No-load line voltage after filter: measured and simulated (simulation not calibrated)';'0.4 档','level 0.4';'电机档 30 Hz','motor mode 30 Hz';'仿真','simulation'
'三种母线电压，同一组工况（仿真；电机用 9.4 \Omega，磁链和摩擦由 12 V 实测校准）','Same cases at three bus voltages (simulated; motor 9.4 \Omega, flux and friction calibrated with 12 V tests)';'（实测母线 ',' (measured bus ';'（没有实测）',' (not measured)';'6 个 MOS 管总损耗','total loss of the 6 MOSFETs';'电机铜损','motor copper loss';'电机 ','motor '
'GM4108H 用现在的程序升到 30 Hz：校准前和校准后（平均值仿真；校准后 12 V、10 Hz 能转，和实物一致，不算独立验证）','GM4108H ramped to 30 Hz with the present program, before and after calibration (averaged simulation; 12 V, 10 Hz now turns like the real motor, not an independent check)';'校准前','before calibration';'校准后','after calibration'
'用来和示波器比较的仿真结果','simulation for comparison with the oscilloscope';'U、V 桥臂，放大 3 个开关周期','legs U and V, 3 switching periods';'U 桥臂对母线负端','leg U to DC negative';'V 桥臂对母线负端','leg V to DC negative';'（上移 16 V）',' (shifted up 16 V)';'滤波后 U-V 线电压','line voltage U-V after filter';'U 桥臂频谱（有效值）','leg U spectrum (RMS)';'滤波前 U-V 频谱（有效值）','line voltage U-V spectrum before filter (RMS)'};
if size(P,2)>2, Q=reshape(P',2,[])'; P=Q(cellfun(@ischar,Q(:,1)),:); end
[~,i]=sort(cellfun(@numel,P(:,1)),'descend'); P=P(i,:);
end
