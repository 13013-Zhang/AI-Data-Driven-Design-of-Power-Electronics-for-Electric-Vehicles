function mdl = evp_build_model(dev)
%EVP_BUILD_MODEL  Inverter built from physical Simscape components.
%   evp_build_model('SiC')  or  evp_build_model('IGBT')
%   Controller, modulator, loss calculation and logger are the unchanged
%   phase-1 files; only the power circuit and the machine are physical.
if nargin < 1, dev = 'SiC'; end
isIGBT = strcmpi(dev, 'IGBT');
mdl  = ['evp_inverter_' upper(dev)];
here = fileparts(mfilename('fullpath'));  addpath(here);
libs = {'simulink','fl_lib','nesl_utility','ee_lib'};
for k = 1:numel(libs), load_system(libs{k}); end
if bdIsLoaded(mdl), close_system(mdl, 0); end
file = fullfile(here, [mdl '.slx']);
if exist(file, 'file'), delete(file); end
new_system(mdl);
load_system(mdl);

S = ev_setup(ev_config('dev', dev));
v = evp_vars(S, 0);
fn = fieldnames(v);
for k = 1:numel(fn), assignin('base', fn{k}, v.(fn{k})); end
set_param(mdl, 'SolverType','Fixed-step', 'Solver','FixedStepDiscrete', ...
    'FixedStep','ev_dt', 'StartTime','0', 'StopTime','ev_Tstop', ...
    'SaveTime','off', 'SaveOutput','off', 'SignalLogging','off', ...
    'ReturnWorkspaceOutputs','on');

E  = 'fl_lib/Electrical/Electrical Elements/';
Se = 'fl_lib/Electrical/Electrical Sensors/';
M  = 'fl_lib/Mechanical/';

% ======================= DC side ===========================================
phys('fl_lib/Electrical/Electrical Sources/DC Voltage Source', 'Battery', 40, 200);
evp_set(blk('Battery'), {'v0'}, 'Constant voltage', 'evp_Voc', 'V');
phys([E 'Resistor'], 'R_batt', 140, 80);
evp_set(blk('R_batt'), {'R'}, 'Resistance', 'evp_Rdc', 'Ohm');
phys([E 'Inductor'], 'L_cable', 240, 80);
evp_set(blk('L_cable'), {'l'}, 'Inductance', 'evp_Ldc', 'H');
set_param(blk('L_cable'), 'i_L_specify','on', 'i_L','0', 'i_L_priority','High');
phys([Se 'Current Sensor'], 'I_batt', 340, 80);
phys([E 'Resistor'], 'R_esr', 420, 160);
evp_set(blk('R_esr'), {'R'}, 'Resistance', 'evp_Resr', 'Ohm');
phys([E 'Capacitor'], 'C_dc', 420, 260);
evp_set(blk('C_dc'), {'c'}, 'Capacitance', 'evp_Cdc', 'F');
set_param(blk('C_dc'), 'vc_specify','on', 'vc','evp_Voc', 'vc_priority','High');
phys([Se 'Voltage Sensor'], 'V_dc', 500, 200);
phys([Se 'Current Sensor'], 'I_inv', 580, 80);
phys([E 'Electrical Reference'], 'Ground', 340, 420);
phys('nesl_utility/Solver Configuration', 'Solver', 240, 420);
set_param(blk('Solver'), 'UseLocalSolver','on', ...
    'LocalSolverChoice','NE_BACKWARD_EULER_ADVANCER', ...
    'LocalSolverSampleTime','ev_dt');

wire('Battery','p', 'R_batt','p');
wire('R_batt','n',  'L_cable','p');
wire('L_cable','n', 'I_batt','p');
wire('I_batt','n',  'R_esr','p');
wire('R_esr','n',   'C_dc','p');
wire('I_batt','n',  'I_inv','p');      % positive rail
wire('I_batt','n',  'V_dc','p');
wire('C_dc','n',    'Battery','n');    % negative rail
wire('V_dc','n',    'Battery','n');
wire('Ground','V',  'Battery','n');
wire('Solver','port','Battery','n');

% ======================= bridge ============================================
leg = 'abc';  side = 'HL';
for j = 1:3
    x = 700 + 260*(j-1);
    for s = 1:2
        tag = [leg(j) side(s)];
        y = 60 + 220*(s-1);
        sw = ['S_' tag];   dp = ['D_' tag];
        phys([E 'Switch'], sw, x, y);
        evp_set(blk(sw), {'Threshold'}, 'Threshold', '0.5', '');
        evp_set(blk(sw), {'G_open'}, 'Open conductance', '1e-6', '1/Ohm');
        phys([E 'Diode'], dp, x+90, y+40);          % anti-parallel / body diode
        set_diode(dp, 'evp_Vf', 'evp_rd');
        if isIGBT
            % IGBT = switch + series diode (threshold V0 and slope r)
            evp_set(blk(sw), {'R_closed'}, 'Closed resistance', '1e-6', 'Ohm');
            q = ['Q_' tag];
            phys([E 'Diode'], q, x, y+90);
            set_diode(q, 'evp_V0', 'evp_r - 1e-6');
            wire(sw,'n', q,'p');
            low = {q, 'n'};
        else
            % SiC MOSFET channel = bidirectional switch with RDS(on)
            evp_set(blk(sw), {'R_closed'}, 'Closed resistance', 'evp_r', 'Ohm');
            low = {sw, 'n'};
        end
        wire(dp,'n', sw,'p');              % diode cathode to upper terminal
        wire(dp,'p', low{1},low{2});       % diode anode to lower terminal
        node.(tag) = {{sw,'p'}, low};
    end
    % upper switch to positive rail, lower switch to negative rail
    wire(node.([leg(j) 'H']){1}{:}, 'I_inv','n');
    wire(node.([leg(j) 'L']){2}{:}, 'Battery','n');
    % phase node
    wire(node.([leg(j) 'H']){2}{:}, node.([leg(j) 'L']){1}{:});
    ia = ['I_' leg(j)];  va = ['V_' leg(j)];
    phys([Se 'Current Sensor'], ia, x+150, 190);
    phys([Se 'Voltage Sensor'], va, x+150, 330);
    wire(node.([leg(j) 'H']){2}{:}, ia,'p');
    wire(ia,'p', va,'p');
    wire(va,'n', 'Battery','n');
end

% ======================= machine and shaft =================================
phys('ee_lib/Electromechanical/Permanent Magnet/PMSM', 'PMSM', 1560, 180);
mb = blk('PMSM');
evp_set(mb, {'nPolePairs'}, 'Number of pole pairs', 'evp_pp', '');
evp_set(mb, {'pm_flux_linkage'}, 'Permanent magnet flux linkage', 'evp_psi', 'Wb');
evp_set(mb, {'Ld'}, 'Stator d-axis inductance, Ld', 'evp_Ld', 'H');
evp_set(mb, {'Lq'}, 'Stator q-axis inductance, Lq', 'evp_Lq', 'H');
evp_set(mb, {'L0'}, 'Stator zero-sequence inductance, L0', 'evp_L0', 'H');
evp_set(mb, {'Rs'}, 'Stator resistance per phase, Rs', 'evp_Rs', 'Ohm');
% the shaft speed is imposed by the source, so the rotor needs no speed target
try
    set_param(mb, 'angular_velocity_specify', 'off');
catch err
    fprintf('Note: rotor speed target not changed (%s)\n', err.message);
end
evp_pmsm_targets(mb);
names = evp_portnames(mb);
if all(ismember({'a','b','c'}, names))
    mp = {'PMSM','a'; 'PMSM','b'; 'PMSM','c'};
else                                        % composite three-phase port
    phys('ee_lib/Connectors & References/Phase Splitter', 'Splitter', 1470, 190);
    wire('Splitter','~', 'PMSM','~');
    mp = {'Splitter','a'; 'Splitter','b'; 'Splitter','c'};
end
for j = 1:3, wire(['I_' leg(j)],'n', mp{j,1}, mp{j,2}); end

phys([M 'Mechanical Sources/Ideal Angular Velocity Source'], 'Speed_Source', 1700, 320);
phys([M 'Mechanical Sensors/Ideal Torque Sensor'], 'Torque_Sensor', 1700, 200);
phys([M 'Mechanical Sensors/Ideal Rotational Motion Sensor'], 'Angle_Sensor', 1700, 80);
phys([M 'Rotational Elements/Mechanical Rotational Reference'], 'Mech_Ref', 1700, 440);
wire('Speed_Source','R', 'Torque_Sensor','R');
wire('Torque_Sensor','C', 'PMSM','R');
wire('Angle_Sensor','R', 'PMSM','R');
wire('Speed_Source','C', 'Mech_Ref','W');
wire('Angle_Sensor','C', 'Mech_Ref','W');
wire('PMSM','C', 'Mech_Ref','W');

% speed command
src('simulink/Sources/Constant', 'Speed_rad_s', 1500, 520, ...
    {'Value','evp_wm', 'SampleTime','ev_dt'});
s2ps('Speed_Source', 'S', 'Speed_rad_s/1', 'rad/s', 1600, 520);

% ======================= measurements ======================================
% every measured signal passes one unit delay (= phase-1 state register)
mux('Mux_iabc', {ps2s('I_a','I','A',40,600), ps2s('I_b','I','A',40,640), ...
                 ps2s('I_c','I','A',40,680)}, 220, 600);
mux('Mux_vp',   {ps2s('V_a','V','V',40,740), ps2s('V_b','V','V',40,780), ...
                 ps2s('V_c','V','V',40,820)}, 220, 740);
sig.iabc = delayed('Mux_iabc/1', 'iabc', '0', true, 300, 610);
sig.vp   = delayed('Mux_vp/1',   'vp',   '0', true, 300, 750);
sig.ang  = delayed(ps2s('Angle_Sensor','A','rad',40,880), 'ang', '0', false, 300, 880);
sig.vdc  = delayed(ps2s('V_dc','V','V',40,920), 'vdc', 'evp_Voc', false, 300, 920);
sig.ib   = delayed(ps2s('I_batt','I','A',40,960), 'ib', '0', false, 300, 960);
sig.iinv = delayed(ps2s('I_inv','I','A',40,1000), 'iinv', '0', false, 300, 1000);
tsens    = ps2s('Torque_Sensor','T','N*m',40,1040);

% ======================= control (phase-1 code, unchanged) =================
sz = ev_sizes();  c = @(n) sprintf('[%d 1]', n);
src('simulink/Sources/Constant', 'Parameters', 40, 1120, ...
    {'Value','ev_pv', 'VectorParams1D','off', 'SampleTime','ev_dt'});
src('simulink/Sources/Digital Clock', 'Clock', 40, 1180, {'SampleTime','ev_dt'});
src('simulink/Sources/Constant', 'Theta_offset', 40, 1240, ...
    {'Value','evp_theta_off', 'SampleTime','ev_dt'});
goto('Parameters/1','p');  goto('Clock/1','t');  goto('Theta_offset/1','thoff');
goto(sig.iabc,'iabc');  goto(sig.vp,'vp');  goto(sig.ang,'ang');
goto(sig.vdc,'vdc');    goto(sig.ib,'ib');  goto(sig.iinv,'iinv');
st = {'xc','xg','xl','xa'};
for k = 1:numel(st)
    n = st{k};
    src('simulink/Discrete/Unit Delay', ['State_' n], 500, 1100+70*k, ...
        {'InitialCondition',['ev_' n '0'], 'SampleTime','ev_dt'});
    from([n '_n'], ['State_' n], 1);
    goto(['State_' n '/1'], n);
end
fcn('Frame', 'evp_frame', {'iabc','ang','vdc','ib','iinv','thoff','p'}, ...
    {'[3 1]','1','1','1','1','1',c(sz.np)}, {'xm','xd','aux','Te'}, ...
    {c(sz.xm),c(sz.xd),c(sz.aux),'1'}, 800, 600);
fcn('Controller_FOC', 'ev_controller', {'t','xm','xd','xc','p'}, ...
    {'1',c(sz.xm),c(sz.xd),c(sz.xc),c(sz.np)}, {'ref','xc_n'}, {c(sz.ref),c(sz.xc)}, 800, 860);
fcn('Modulator_PWM', 'ev_modulator', {'t','ref','xg','p'}, ...
    {'1',c(sz.ref),c(sz.xg),c(sz.np)}, {'g','um','xg_n'}, {c(6),c(3),c(sz.xg)}, 800, 1060);
src('simulink/Discrete/Unit Delay', 'Gate_delay', 1100, 1060, ...
    {'InitialCondition','0', 'SampleTime','ev_dt'});
from('g','Gate_delay',1);  goto('Gate_delay/1','gd');
fcn('Loss_Calculator', 'ev_bridge', {'gd','xm','xd','xl','p'}, ...
    {c(6),c(sz.xm),c(sz.xd),c(sz.xl),c(sz.np)}, {'vp_calc','aux_calc','xl_n'}, ...
    {c(3),c(sz.aux),c(sz.xl)}, 800, 1260);
fcn('Measurements', 'ev_logger', ...
    {'t','xm','xd','ref','um','gd','vp','aux','xl_n','Te','xa','p'}, ...
    {'1',c(sz.xm),c(sz.xd),c(sz.ref),c(3),c(6),c(3),c(sz.aux),c(sz.xl),'1',c(sz.xa),c(sz.np)}, ...
    {'ylog','xa_n'}, {c(sz.y),c(sz.xa)}, 1300, 600);
term = {'vp_calc','aux_calc'};
for k = 1:2
    src('simulink/Sinks/Terminator', ['Term_' term{k}], 1100, 1300+50*k, {});
    from(term{k}, ['Term_' term{k}], 1);
end

% gates -> physical switches
src('simulink/Math Operations/Gain', 'Gate_enable', 1100, 960, {'Gain','evp_gate_en'});
src('simulink/Math Operations/Reshape', 'Gate_1D', 1180, 960, ...
    {'OutputDimensionality','1-D array'});
src('simulink/Signal Routing/Demux', 'Gate_demux', 1260, 940, {'Outputs','6'});
from('g','Gate_enable',1);
add_line(mdl, 'Gate_enable/1', 'Gate_1D/1');
add_line(mdl, 'Gate_1D/1', 'Gate_demux/1');
tags = {'aH','aL','bH','bL','cH','cL'};
for k = 1:6
    s2ps(['S_' tags{k}], 'vT', sprintf('Gate_demux/%d', k), '1', 1340, 880+40*k);
end

% logging
tows('Log', 'ylog', 1600, 620);          from('ylog','Log',1);
tows('Log_torque', 'tsens', 1600, 1040); add_line(mdl, tsens, 'Log_torque/1', 'autorouting','on');
src('simulink/Signal Routing/Mux', 'Mux_cal', 1500, 1120, {'Inputs','2'});
add_line(mdl, 'Delay_ang/1', 'Mux_cal/1', 'autorouting','on');
add_line(mdl, 'Delay_vp/1',  'Mux_cal/2', 'autorouting','on');
tows('Log_cal', 'calog', 1600, 1130);    add_line(mdl, 'Mux_cal/1', 'Log_cal/1');

clear evp_run_case            % forget a stored angle calibration
save_system(mdl, file);
set_param(mdl, 'SimulationCommand', 'update');
save_system(mdl);
fprintf('Physical model "%s" built and compiled:\n  %s\n', mdl, file);
open_system(mdl);

% ---------------------------------------------------------------- helpers
    function p = blk(name), p = [mdl '/' name]; end
    function phys(lib, name, x, y)
        add_block(evp_lib(lib), blk(name), 'Position', [x y x+40 y+40]);
    end
    function src(lib, name, x, y, args)
        add_block(lib, blk(name), 'Position', [x y x+50 y+30], args{:});
    end
    function wire(b1, p1, b2, p2)
        simscape.addConnection(blk(b1), evp_port(blk(b1), p1), ...
                               blk(b2), evp_port(blk(b2), p2));
    end
    function set_diode(name, vf, ron)
        evp_set(blk(name), {'Vf'},  'Forward voltage', vf, 'V');
        evp_set(blk(name), {'Ron'}, 'On resistance',   ron, 'Ohm');
        evp_set(blk(name), {'Goff'},'Off conductance', '1e-6', '1/Ohm');
    end
    function out = ps2s(sensor, port, unit, x, y)
        name = ['PS2S_' sensor];
        add_block(evp_lib('nesl_utility/PS-Simulink Converter'), blk(name), ...
            'Position', [x y x+30 y+20]);
        set_param(blk(name), 'Unit', unit);
        simscape.addConnection(blk(sensor), evp_port(blk(sensor), port), ...
            blk(name), evp_port(blk(name), 'I'));
        out = [name '/1'];
    end
    function s2ps(target, port, slsrc, unit, x, y)
        name = ['S2PS_' target];
        add_block(evp_lib('nesl_utility/Simulink-PS Converter'), blk(name), ...
            'Position', [x y x+30 y+20]);
        set_param(blk(name), 'Unit', unit);
        add_line(mdl, slsrc, [name '/1'], 'autorouting','on');
        simscape.addConnection(blk(name), evp_port(blk(name), 'O'), ...
            blk(target), evp_port(blk(target), port));
    end
    function mux(name, ins, x, y)
        src('simulink/Signal Routing/Mux', name, x, y, {'Inputs', num2str(numel(ins))});
        for i = 1:numel(ins), add_line(mdl, ins{i}, sprintf('%s/%d', name, i), 'autorouting','on'); end
    end
    function out = delayed(from_, name, ic, column, x, y)
        d = ['Delay_' name];
        src('simulink/Discrete/Unit Delay', d, x, y, {'InitialCondition',ic, 'SampleTime','ev_dt'});
        add_line(mdl, from_, [d '/1'], 'autorouting','on');
        out = [d '/1'];
        if column
            r = ['Col_' name];
            src('simulink/Math Operations/Reshape', r, x+80, y, ...
                {'OutputDimensionality','Column vector (2-D)'});
            add_line(mdl, out, [r '/1']);
            out = [r '/1'];
        end
    end
    function goto(source, tag)
        name = ['Goto_' tag];
        h = get_param(blk(strtok(source,'/')), 'Position');
        add_block('simulink/Signal Routing/Goto', blk(name), 'GotoTag', tag, ...
            'ShowName','off', 'Position', [h(3)+40 h(2) h(3)+100 h(2)+18]);
        add_line(mdl, source, [name '/1'], 'autorouting','on');
    end
    function from(tag, dst, port)
        name = sprintf('From_%s_%s_%d', tag, dst, port);
        ph = get_param(blk(dst), 'PortHandles');
        xy = get_param(ph.Inport(port), 'Position');
        add_block('simulink/Signal Routing/From', blk(name), 'GotoTag', tag, ...
            'ShowName','off', 'Position', [xy(1)-110 xy(2)-9 xy(1)-50 xy(2)+9]);
        add_line(mdl, [name '/1'], sprintf('%s/%d', dst, port));
    end
    function fcn(name, func, in, insz, out, outsz, x, y)
        path = blk(name);
        h = max(60, 24*max(numel(in), numel(out)));
        add_block('simulink/User-Defined Functions/MATLAB Function', path, ...
            'Position', [x y x+180 y+h]);
        code = sprintf('function [%s] = fcn(%s)\n%%#codegen\n[%s] = %s(%s);\nend\n', ...
            strjoin(out, ','), strjoin(in, ','), strjoin(out, ','), func, strjoin(in, ','));
        chart = find(sfroot, '-isa', 'Stateflow.EMChart', 'Path', path);
        chart.Script = code;
        all_names = [in out];  all_sizes = [insz outsz];
        for i = 1:numel(all_names)
            dd = find(chart, '-isa', 'Stateflow.Data', 'Name', all_names{i});
            dd.Props.Array.Size = all_sizes{i};
        end
        for i = 1:numel(in), from(in{i}, name, i); end
        for i = 1:numel(out)
            ph = get_param(path, 'PortHandles');
            xyo = get_param(ph.Outport(i), 'Position');
            g = ['Goto_' out{i}];
            add_block('simulink/Signal Routing/Goto', blk(g), 'GotoTag', out{i}, ...
                'ShowName','off', 'Position', [xyo(1)+40 xyo(2)-9 xyo(1)+100 xyo(2)+9]);
            add_line(mdl, sprintf('%s/%d', name, i), [g '/1']);
        end
    end
    function tows(name, var, x, y)
        src('simulink/Sinks/To Workspace', name, x, y, {'VariableName',var, ...
            'SaveFormat','Array', 'Decimation','ev_dec', 'MaxDataPoints','inf'});
    end
end
