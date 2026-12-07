function mdl = ev_build_model(mdl)
%EV_BUILD_MODEL  Create the Simulink inverter model entirely from code.
%   All blocks are standard Simulink blocks; each MATLAB Function block is a
%   two-line wrapper around one ev_*.m file, so no toolbox beyond Simulink is
%   required and no manual wiring is needed.
if nargin < 1, mdl = 'ev_inverter_model'; end
here = fileparts(mfilename('fullpath'));
addpath(here);
load_system('simulink');
if bdIsLoaded(mdl), close_system(mdl, 0); end
file = fullfile(here, [mdl '.slx']);
if exist(file, 'file'), delete(file); end
new_system(mdl);
S = ev_setup(ev_config());
ev_assign_base(S);                       % variables the model refers to
set_param(mdl, 'SolverType','Fixed-step', 'Solver','FixedStepDiscrete', ...
    'FixedStep','ev_dt', 'StartTime','0', 'StopTime','ev_Tstop', ...
    'SaveTime','off', 'SaveOutput','off', 'SignalLogging','off', ...
    'ReturnWorkspaceOutputs','on');
sz = ev_sizes();

% ---------------- parameter vector and clock ------------------------------
add_block('simulink/Sources/Constant', [mdl '/Parameters'], ...
    'Value','ev_pv', 'VectorParams1D','off', 'SampleTime','ev_dt', ...
    'Position', [40 40 120 70]);
goto('Parameters', 1, 'p', [150 42]);
add_block('simulink/Sources/Digital Clock', [mdl '/Clock'], ...
    'SampleTime','ev_dt', 'Position', [40 110 100 140]);
goto('Clock', 1, 't', [150 112]);

% ---------------- state registers (one Unit Delay per subsystem) ----------
st = {'xc','xg','xl','xm','xd','xa'};
for k = 1:numel(st)
    n = st{k};
    add_block('simulink/Discrete/Unit Delay', [mdl '/State_' n], ...
        'InitialCondition', ['ev_' n '0'], 'SampleTime', 'ev_dt', ...
        'Position', [330 40+70*(k-1) 370 80+70*(k-1)]);
    from([n '_n'], ['State_' n], 1);
    goto(['State_' n], 1, n, [400 48+70*(k-1)]);
end

% ---------------- functional blocks ---------------------------------------
c = @(n) sprintf('[%d 1]', n);
%      name           function        inputs / sizes                       outputs / goto tags / sizes
fcn('Controller_FOC', 'ev_controller', {'t','xm','xd','xc','p'}, ...
    {'1',c(sz.xm),c(sz.xd),c(sz.xc),c(sz.np)}, {'ref','xc_n'}, {c(sz.ref),c(sz.xc)}, [650 40]);
fcn('Modulator_PWM', 'ev_modulator', {'t','ref','xg','p'}, ...
    {'1',c(sz.ref),c(sz.xg),c(sz.np)}, {'g','um','xg_n'}, {c(6),c(3),c(sz.xg)}, [650 240]);
fcn('Inverter_Bridge', 'ev_bridge', {'g','xm','xd','xl','p'}, ...
    {c(6),c(sz.xm),c(sz.xd),c(sz.xl),c(sz.np)}, {'vp','aux','xl_n'}, {c(3),c(sz.aux),c(sz.xl)}, [650 430]);
fcn('Battery_DCLink', 'ev_dclink', {'aux','xd','p'}, ...
    {c(sz.aux),c(sz.xd),c(sz.np)}, {'xd_n'}, {c(sz.xd)}, [650 640]);
fcn('PMSM_Motor', 'ev_pmsm', {'vp','xm','p'}, ...
    {c(3),c(sz.xm),c(sz.np)}, {'xm_n','Te'}, {c(sz.xm),'1'}, [650 800]);
fcn('Measurements', 'ev_logger', ...
    {'t','xm','xd','ref','um','g','vp','aux','xl_n','Te','xa','p'}, ...
    {'1',c(sz.xm),c(sz.xd),c(sz.ref),c(3),c(6),c(3),c(sz.aux),c(sz.xl),'1',c(sz.xa),c(sz.np)}, ...
    {'ylog','xa_n'}, {c(sz.y),c(sz.xa)}, [1150 200]);

% ---------------- logging and scopes ---------------------------------------
add_block('simulink/Sinks/To Workspace', [mdl '/Log'], ...
    'VariableName','ylog', 'SaveFormat','Array', 'Decimation','ev_dec', ...
    'MaxDataPoints','inf', 'Position', [1500 210 1580 240]);
from('ylog', 'Log', 1);
sc = {'Scope_PoleVoltage','vp'; 'Scope_Gates','g'; 'Scope_Current_Iinv','aux'; ...
      'Scope_DCLink','xd'; 'Scope_Torque','Te'; 'Scope_Modulation','um'};
for k = 1:size(sc,1)
    add_block('simulink/Sinks/Scope', [mdl '/' sc{k,1}], ...
        'Position', [1500 300+70*(k-1) 1540 340+70*(k-1)]);
    from(sc{k,2}, sc{k,1}, 1);
end
set_param(mdl, 'PreLoadFcn', 'if ~exist(''ev_pv'',''var''), ev_assign_base(ev_setup(ev_config())); end');
save_system(mdl, file);
set_param(mdl, 'SimulationCommand', 'update');   % compile check
save_system(mdl);
fprintf('Model "%s" built and compiled successfully:\n  %s\n', mdl, file);
open_system(mdl);

    % ------------------------------------------------------------------ helpers
    function goto(src, port, tag, xy)
        name = ['Goto_' tag];
        add_block('simulink/Signal Routing/Goto', [mdl '/' name], 'GotoTag', tag, ...
            'ShowName','off', 'Position', [xy(1) xy(2) xy(1)+70 xy(2)+22]);
        add_line(mdl, sprintf('%s/%d', src, port), [name '/1']);
    end
    function from(tag, dst, port)
        name = sprintf('From_%s_%s_%d', tag, dst, port);
        ph = get_param([mdl '/' dst], 'PortHandles');
        xy = get_param(ph.Inport(port), 'Position');
        add_block('simulink/Signal Routing/From', [mdl '/' name], 'GotoTag', tag, ...
            'ShowName','off', 'Position', [xy(1)-130 xy(2)-10 xy(1)-60 xy(2)+10]);
        add_line(mdl, [name '/1'], sprintf('%s/%d', dst, port));
    end
    function fcn(blk, func, in, insz, out, outsz, xy)
        path = [mdl '/' blk];
        h = max(60, 28*max(numel(in), numel(out)));
        if strcmp(blk,'Measurements'), h = 340; end
        add_block('simulink/User-Defined Functions/MATLAB Function', path, ...
            'Position', [xy(1) xy(2) xy(1)+180 xy(2)+min(h,340)]);
        code = sprintf('function [%s] = fcn(%s)\n%%#codegen\n[%s] = %s(%s);\nend\n', ...
            strjoin(out, ','), strjoin(in, ','), strjoin(out, ','), func, strjoin(in, ','));
        chart = find(sfroot, '-isa', 'Stateflow.EMChart', 'Path', path);
        if isempty(chart), error('Cannot access MATLAB Function block %s', path); end
        chart.Script = code;
        % declare every signal size explicitly (no size-inference failures)
        all_names = [in out];  all_sizes = [insz outsz];
        for i = 1:numel(all_names)
            dd = find(chart, '-isa', 'Stateflow.Data', 'Name', all_names{i});
            dd.Props.Array.Size = all_sizes{i};
        end
        for i = 1:numel(in), from(in{i}, blk, i); end
        for i = 1:numel(out)
            ph = get_param(path, 'PortHandles');
            q = get_param(ph.Outport(i), 'Position');
            goto(blk, i, out{i}, [q(1)+50, q(2)-11]);
        end
    end
end
