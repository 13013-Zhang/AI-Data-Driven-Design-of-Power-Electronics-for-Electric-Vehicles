function ev_check_b()
%EV_CHECK_B  用电路模型（模型 B）复核 GPR 选出的 4 种器件的设计，每个 5 个工况
root=ev_setup; r=fullfile(root,'results','opt'); f=fullfile(r,'check_modelB_v2.csv'); V=ev_rd(fullfile(r,'verify_v2.csv')); V=V(strcmp(V.from,'GPR_s1_Lfix_v2')&V.ok==1,:); Q=ev_opt_problem(2); O=table(); n=0; warning('off','all');
if isfile(f), O=ev_rd(f); end
for d={'sic1200','sic750','igbt1200','igbt750'}
    z=V(strcmp(V.dev,d{1}),:); if isempty(z), fprintf('没有合格的 %s 设计\n',d{1}); n=n+5; continue, end
    [~,i]=min(z.cost); z=z(i,:); D=ev_devices(z.dev{1}); W=ev_cost_volume(z.dev{1},z.nCap); vb=400*(1+(D.VCES>750));
    for k=1:size(Q.pts,1)
        s=Q.pts(k,1); T=Q.pts(k,2); n=n+1; if ~isempty(O) && any(strcmp(O.dev,z.dev{1})&O.speed==s&O.torque==T), continue, end
        f1=s/60*4; nS=max(1,ceil(max(3e-3,30/z.fsw)*f1)); nM=max(1,ceil(5e-3*f1));
        C=ev_case('Vdc',vb,'dev',z.dev{1},'mod',z.mod{1},'fsw',z.fsw,'speed',s,'torque',T,'Lscale',z.Lscale,'Cdc',W.Cdc,'RgOn',D.RgOn*z.RgOnX,'RgOff',D.RgOff*z.RgOffX,'nSettle',nS,'nMeas',nM);
        A=ev_run(C,'A'); C.maxTjIter=2; B=ev_run(C,'B',[A.TjT A.TjD]); Simulink.sdi.clear;
        O=[O;table(z.dev,s,T,Q.pts(k,3),A.eff,B.eff,A.THDi,B.THDi,max(A.TjT,A.TjD),max(B.TjT,B.TjD),A.IcapRms,B.IcapRms,'VariableNames',{'dev','speed','torque','w','effA','effB','THDA','THDB','TjA','TjB','IcapA','IcapB'})]; writetable(O,f); ev_note('c_modelb',n,20); %#ok<AGROW>
    end
end
end
