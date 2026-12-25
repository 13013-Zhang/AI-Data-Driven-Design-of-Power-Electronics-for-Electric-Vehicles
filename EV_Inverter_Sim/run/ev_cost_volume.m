function V = ev_cost_volume(dev,nCap)
%EV_COST_VOLUME  一台逆变器的体积 (L) 和零件成本 (美元)。V = ev_cost_volume('sic1200',5)
% nCap = 母线电容的并联个数。数据和出处见 config/ev_cost_data.m
K=ev_cost_data(dev); L=@(d) prod(d)*1e-6;
A=K.nMod*prod(K.dim(1:2));
V.volModule=K.nMod*L(K.dim); V.volCooler=A*K.hCooler*1e-6; V.volBoards=A*K.hBoards*1e-6; V.volCap=nCap*L(K.cap.dim);
V.volume=(V.volModule+V.volCooler+V.volBoards+V.volCap)/K.pack;
V.costModule=K.nMod*K.price; V.costCap=nCap*K.cap.price; V.costOther=K.coolerCost+K.otherCost;
V.cost=V.costModule+V.costCap+V.costOther;
V.Cdc=nCap*K.cap.C; V.IcapMax=nCap*K.cap.Irms; V.nCap=nCap;
end
