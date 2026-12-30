function L = hv_cases()
%HV_CASES  画波形用的高压工况：编号、名称、模型（A 纯 Simulink，B Simscape）、ev_case 参数
% 没有写明的参数用默认值：SVPWM、10 kHz、电机负载、4000 rpm、150 Nm
L={'D1','400 V IGBT（igbt750）','A',{'Vdc',400,'dev','igbt750'}
   'D2','400 V SiC（sic750）','A',{'Vdc',400,'dev','sic750'}
   'D3','800 V IGBT（igbt1200）','A',{'Vdc',800,'dev','igbt1200'}
   'D4','800 V SiC（sic1200）','A',{'Vdc',800,'dev','sic1200'}
   'D5','1000 V IGBT（igbt1700）','A',{'Vdc',1000,'dev','igbt1700'}
   'D6','1000 V SiC（sic1700）','A',{'Vdc',1000,'dev','sic1700'}
   'M1','800 V SiC，六步方波','A',{'Vdc',800,'dev','sic1200','mod','SIXSTEP'}
   'M2','800 V SiC，SPWM','A',{'Vdc',800,'dev','sic1200','mod','SPWM'}
   'M3','800 V SiC，THIPWM','A',{'Vdc',800,'dev','sic1200','mod','THIPWM'}
   'M4','800 V SiC，DPWM','A',{'Vdc',800,'dev','sic1200','mod','DPWM'}
   'S1','800 V SiC，轻载 20 Nm','A',{'Vdc',800,'dev','sic1200','torque',20}
   'S2','800 V SiC，高速 10000 rpm、100 Nm','A',{'Vdc',800,'dev','sic1200','speed',10000,'torque',100}
   'S3','800 V SiC，开关频率 20 kHz','A',{'Vdc',800,'dev','sic1200','fsw',20e3}
   'R1','400 V SiC，RL 负载','A',{'Vdc',400,'dev','sic750','load','RL'}
   'R2','800 V SiC，RL 负载','A',{'Vdc',800,'dev','sic1200','load','RL'}
   'R3','1000 V SiC，RL 负载','A',{'Vdc',1000,'dev','sic1700','load','RL'}
   'B1','400 V IGBT，模型 B','B',{'Vdc',400,'dev','igbt750'}
   'B2','800 V SiC，模型 B','B',{'Vdc',800,'dev','sic1200'}};
end
