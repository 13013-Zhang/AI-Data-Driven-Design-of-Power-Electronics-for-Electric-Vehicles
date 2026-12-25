function ev_lit16()
%EV_LIT16  用 Simulink（模型 A）计算文献对比用到的 16 个工况，核对 literature_check 里的 Python 重算
L={'igbt750',420,4300,150;'igbt750',420,4150,100;'igbt750',420,2900,50;'igbt750',420,1850,200;'sic750',420,4300,150;'sic750',420,4150,100;'sic750',420,2900,50;'sic750',420,1850,200
   'igbt1200',800,1500,22;'igbt1200',800,2500,52;'igbt1200',800,3500,22;'igbt1200',800,5400,23;'sic1200',800,1500,22;'sic1200',800,2500,52;'sic1200',800,3500,22;'sic1200',800,5400,23};
O=table();
for k=1:size(L,1)
    f1=L{k,3}/60*4; a={}; if L{k,2}==800, a={'tdead',2e-6}; end
    C=ev_case('Vdc',L{k,2},'dev',L{k,1},'mod','SVPWM','fsw',10e3,'speed',L{k,3},'torque',L{k,4},a{:},'nSettle',max(1,ceil(.02*f1)),'nMeas',max(1,ceil(.02*f1)));
    R=ev_run(C,'A'); r=table(L(k,1),L{k,2},L{k,3},L{k,4},R.Pout,R.Ploss,R.eff,R.I1pk,max(R.TjT,R.TjD),R.THDi,R.Te,'VariableNames',{'dev','Vdc','speed','torque','Pout_W','loss_W','eff','I1pk_A','Tj','THD','torque_sim'}); O=[O;r]; %#ok<AGROW>
    writetable(O,'literature_check/simulink_16cases.csv');
end
disp(O)
end
