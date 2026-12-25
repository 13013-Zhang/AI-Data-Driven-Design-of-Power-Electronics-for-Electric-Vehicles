function S = ev_ml_data()
%EV_ML_DATA  读取训练数据，生成输入 X、输出 Y 和 训练/验证/测试 划分 (70/15/15)
% 只用 valid=1 的点。按"器件 x 调制"分层划分，随机种子固定，结果可重复。
root=ev_setup; f=fullfile(root,'results','dataset_all.csv'); o=detectImportOptions(f); o=setvartype(o,{'dev','mod','msg'},'char'); T=readtable(f,o); T=T(T.valid==1,:);
S.T=T; S.X=ev_ml_features(T);
% 输出：损耗率、温升、THD、纹波都跨越几个数量级，取对数后更容易学习
S.names={'loss','TjT','TjD','THDi','IcapRms','dVdcPct','volume','cost'};
S.Y=[log(T.Ploss./(T.Pout+T.Ploss)) log(T.TjT-65+1) log(T.TjD-65+1) log(T.THDi) log(T.IcapRms) log(T.dVdcPct) log(T.volume) log(T.cost)];
S.use=true(size(S.Y)); S.use(:,2)=T.TjT<249; S.use(:,3)=T.TjD<249;   % 250 度是计算上限而不是真实温度，不用于训练温度模型
rng(1); g=findgroups(strcat(T.dev,T.mod)); S.set=zeros(height(T),1);
for k=1:max(g), i=find(g==k); i=i(randperm(numel(i))); n=numel(i); a=round(.7*n); b=round(.85*n); S.set(i(1:a))=1; S.set(i(a+1:b))=2; S.set(i(b+1:end))=3; end
end
