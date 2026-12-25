function X = ev_ml_features(T)
%EV_ML_FEATURES  设计参数 -> 模型输入（器件和调制用 0/1 编码，其余缩放到约 0..1）
dv={'igbt750','sic750','igbt1200','sic1200','igbt1700','sic1700'}; md={'SIXSTEP','SPWM','THIPWM','SVPWM','DPWM'};
X=[double(string(T.dev)==string(dv)) double(string(T.mod)==string(md)) ...
   log(T.fsw/4e3)/log(10) (T.nCap-2)/10 (T.RgOnX-1)/2 (T.RgOffX-1)/2 (T.Lscale-0.7)/0.8 (T.speed-1000)/11000 log(T.torque/20)/log(16)];
end
