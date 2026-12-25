function S = ev_scenario(N)
%EV_SCENARIO  敏感性分析用的全局假设。不带参数 = 读取当前值；ev_scenario(struct('dTf',10)) = 只改给出的几项；ev_scenario('reset') = 恢复默认
% dTf 冷却液温度变化 (K) | kRth 热阻倍数 | kSw 开关损耗倍数 | kMod 模块价格倍数 | kCap 电容价格倍数 | kSiC SiC 模块价格倍数 | kE0 给三种 SiC 加上小电流时的电容开关损耗（0 = 不加，即改前的模型；1 = 每周期一次硬切换，默认；2 = 两次），数值见 literature_check
persistent C; D=struct('dTf',0,'kRth',1,'kSw',1,'kMod',1,'kCap',1,'kSiC',1,'kE0',1);
if isempty(C), C=D; end
if nargin, C=D; if isstruct(N), for f=fieldnames(N)', assert(isfield(D,f{1}),'没有名为 %s 的假设',f{1}); C.(f{1})=N.(f{1}); end, end, end
S=C;
end
