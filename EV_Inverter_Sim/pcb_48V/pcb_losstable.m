function T = pcb_losstable(V,Tj)
%PCB_LOSSTABLE  用单桥臂详细模型算开关能量，存成 loss_table.csv。快速模型按电流和母线电压查这张表。
% Eon、Eoff 是详细模型比快速模型多出来的能量，避免重复计算导通、体二极管和 0.5*Ceq*V^2
if nargin<1, V=[12 24 48]; end
if nargin<2, Tj=25; end
here=fileparts(mfilename('fullpath')); mdl='PCB_48V_leg'; load_system(fullfile(here,[mdl '.slx'])); I=[0.1 0.5 1 2 4 6 8]; T=[];
for v0=V, for i0=I
    P=pcb_case('Vdc',v0,'Itest',i0,'Tj',Tj); o=sim(Simulink.SimulationInput(mdl).setVariable('P',P)); [t,k]=unique(o.y.time); y=o.y.signals.values(k,:);
    p=v0*y(:,1)-i0*y(:,2); W=cumtrapz(t,p); g=@(a) interp1(t,W,a*1e-6); C=i0^2*P.Rds*1e-6; D=i0*(P.VfD+i0*P.RonD)*1e-6;
    Eon=g(8)-g(4.5)-0.5*D-3*C-0.5*P.Ceq*v0^2; Eoff=g(18.5)-g(14)-3.5*C-D; vs=y(:,2); k=t>4.9e-6&t<7e-6; r=vs(k); tr=t(k); kf=t>14.9e-6; c=@(x,q,l,s) x(find(s*(q-l)>0,1));
    T=[T; table(v0,i0,Tj,Eon*1e6,Eoff*1e6,1e9*(c(tr,r,0.9*v0,1)-c(tr,r,0.1*v0,1)),1e9*(c(t(kf),vs(kf),0.1*v0,-1)-c(t(kf),vs(kf),0.9*v0,-1)),max(vs),max(y(k,4)),'VariableNames',{'Vdc','I','Tj','Eon_uJ','Eoff_uJ','rise_ns','fall_ns','Spk','VgsL_bump'})]; %#ok<AGROW>
end, end
end
