function R = ev_metrics(y,P,C)
%EV_METRICS  取最后 nMeas 个基波周期计算性能指标

N=round(C.nMeas/P.f1/P.Ts); y=y(end-N:end-1,:); t=(0:N-1)'*P.Ts;
i=y(:,1:3); v=y(:,4:6); vdc=y(:,7); ib=y(:,8); Te=y(:,9); E=y(:,10:14);
T=N*P.Ts; R.Pout=mean(sum(v.*i,2)); R.Pin=mean(vdc.*ib);
Pl=(E(end,:)-E(1,:))/T; R.PcondT=Pl(1); R.PcondD=Pl(2); R.Pon=Pl(3); R.Poff=Pl(4); R.Prec=Pl(5);
R.Ploss=sum(Pl); R.eff=100*R.Pout/(R.Pout+R.Ploss);
e=exp(-1j*2*pi*P.f1*t); I1=2*mean(i.*e); I1=I1-mean(I1); R.I1pk=mean(abs(I1));
vab=v(:,1)-v(:,2); V1=2*mean(vab.*e); R.Vab1pk=abs(V1);
ac=i-mean(i); rms2=mean(ac.^2); R.THDi=100*mean(sqrt(max(rms2-abs(I1).^2/2,0))./(abs(I1)/sqrt(2)));
R.THDv=100*sqrt(max(mean(vab.^2)-abs(V1)^2/2,0))/(abs(V1)/sqrt(2));
R.Irms=mean(sqrt(mean(i.^2))); R.Ipk=max(abs(i(:)));
ic=ib-sum(i.*(v>vdc/2),2); R.IcapRms=sqrt(mean((ic-mean(ic)).^2));   % 母线电容纹波电流 = 电池电流 - 逆变器输入电流
R.Te=mean(Te); R.TeRipple=max(Te)-min(Te); R.dVdc=max(vdc)-min(vdc);
end
