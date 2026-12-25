function [Y,S] = ev_ml_predict(kind,T)
%EV_ML_PREDICT  用训练好的模型预测。T 是含 dev,mod,fsw,nCap,RgOnX,RgOffX,Lscale,speed,torque 的表。
% Y 的列：效率 | 晶体管结温 | 二极管结温 | THD | 电容纹波电流 | 母线波动 | 体积 | 成本
persistent C; if isempty(C), C=struct(); end
S={'loss','TjT','TjD','THDi','IcapRms','dVdcPct','volume','cost'};
if ~isfield(C,kind), r=fullfile(ev_setup,'results','ml'); C.(kind)=cell(1,8); for j=1:8, q=load(fullfile(r,[kind '_' S{j} '.mat']),'R'); C.(kind){j}=q.R.model; end, end
X=ev_ml_features(T); Y=zeros(height(T),8); for j=1:8, Y(:,j)=predict(C.(kind){j},X); end
Y=ev_ml_out(Y);
end
