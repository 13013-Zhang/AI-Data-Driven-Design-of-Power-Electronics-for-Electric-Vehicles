function cases = ev_study(id, quick)
%EV_STUDY  Test matrix. Returns a cell array of case configurations.
if nargin < 2, quick = false; end
V  = [400 800];  D = {'IGBT','SiC'};
base = {};
if quick, base = {'dt_target',100e-9,'n_tj',1,'n_meas',2}; end
cases = {};
switch id
    case 'S1_validation'      % ideal SPWM against closed-form equations
        for v = V, for k = 1:2
            add({'Vdc',v,'dev',D{k},'mod','SPWM','speed',3500,'tdead',0,'dtc',0});
        end, end
    case 'S2_modulation'      % 2 voltages x 2 devices x 8 methods
        mods = ev_mod_list();
        for v = V, for k = 1:2, for j = 1:numel(mods)
            add({'Vdc',v,'dev',D{k},'mod',mods{j}});
        end, end, end
    case 'S3_fsw'             % switching-frequency sweep
        for v = V, for k = 1:2, for mm = {'SVPWM','DPWM1'}
            for f = [5 10 15 20 30 40]*1e3
                add({'Vdc',v,'dev',D{k},'mod',mm{1},'fsw',f});
            end
        end, end, end
    case 'S4_loadmap'         % speed-torque efficiency map
        for v = V, for k = 1:2
            for n = [1500 3000 4500 6000], for T = [40 90 140]
                add({'Vdc',v,'dev',D{k},'speed',n,'torque',T});
            end, end
        end, end
    case 'S5_dcutil'          % DC-link utilisation near the voltage limit
        for mm = {'SPWM','THIPWM','SVPWM','DPWM1'}
            for n = [3500 4000 4500 5000]
                add({'Vdc',400,'dev','SiC','mod',mm{1},'speed',n,'torque',160});
            end
        end
    case 'S6_cdc'             % DC-link capacitance sweep
        for v = V
            if v == 400, C = [200 350 500 700 900]*1e-6;
            else,        C = [100 200 300 450 600]*1e-6; end
            for j = 1:numel(C), add({'Vdc',v,'dev','SiC','Cdc',C(j)}); end
        end
    case 'S7_deadtime'        % dead-time compensation off / on
        for v = V, for k = 1:2, for x = [0 1]
            add({'Vdc',v,'dev',D{k},'dtc',x});
        end, end, end
    case 'S8_transient'       % torque step 90 -> 180 Nm
        for v = V, for k = 1:2
            add({'Vdc',v,'dev',D{k},'torque',90,'torque2',180,'t_step',12e-3});
        end, end
    otherwise
        error('ev_study: unknown study %s', id);
end
    function add(opts)
        cases{end+1} = ev_config(opts{:}, base{:});
    end
end
